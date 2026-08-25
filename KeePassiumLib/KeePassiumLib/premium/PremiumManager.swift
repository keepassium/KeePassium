//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
// 
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation
import StoreKit
import UIKit

public enum InAppProduct: String, Codable {
    public enum Kind {
        case premium
        case donation
    }
    public enum Period {
        case oneTime
        case yearly
        case monthly
        case other
    }

    static let allForever = [.forever, forever2]

    case betaForever = "com.keepassium.ios.iap.beta.forever"

    case forever = "com.keepassium.ios.iap.forever"
    case forever2 = "com.keepassium.ios.iap.forever.2"
    case montlySubscription = "com.keepassium.ios.iap.subscription.1month"
    case yearlySubscription = "com.keepassium.ios.iap.subscription.1year"
    case version88 = "com.keepassium.ios.iap.version.88"
    case version96 = "com.keepassium.ios.iap.version.96"
    case version99 = "com.keepassium.ios.iap.version.99"
    case version120 = "com.keepassium.ios.iap.version.120"
    case version139 = "com.keepassium.ios.iap.version.139"
    case version154 = "com.keepassium.ios.iap.version.154"
    case version166 = "com.keepassium.ios.iap.version.166"

    case donationSmall = "com.keepassium.ios.donation.small"
    case donationMedium = "com.keepassium.ios.donation.medium"
    case donationLarge = "com.keepassium.ios.donation.large"

    public var period: Period {
        return InAppProduct.period(productIdentifier: self.rawValue)
    }

    public var isSubscription: Bool {
        switch self {
        case .forever,
             .forever2,
             .betaForever:
            return false
        case .montlySubscription,
             .yearlySubscription:
            return true
        case .version88,
             .version96,
             .version99,
             .version120,
             .version139,
             .version154,
             .version166:
            return false
        case .donationSmall,
             .donationMedium,
             .donationLarge:
            return false
        }
    }

    public var isVersionPurchase: Bool {
        switch self {
        case .version88,
             .version96,
             .version99,
             .version120,
             .version139,
             .version154,
             .version166:
            return true
        case .betaForever,
             .forever,
             .forever2,
             .montlySubscription,
             .yearlySubscription:
            return false
        case .donationSmall,
             .donationMedium,
             .donationLarge:
            return false
        }
    }

    public var kind: Kind {
        switch self {
        case .betaForever,
             .forever,
             .forever2,
             .montlySubscription,
             .yearlySubscription,
             .version88,
             .version96,
             .version99,
             .version120,
             .version139,
             .version154,
             .version166:
            return .premium
        case .donationSmall,
             .donationMedium,
             .donationLarge:
            return .donation
        }
    }

    public static func period(productIdentifier: String) -> Period {
        if productIdentifier.contains(".forever") {
            return .oneTime
        } else if productIdentifier.contains(".1year") {
            return .yearly
        } else if productIdentifier.contains(".1month") {
            return .monthly
        } else if productIdentifier.contains(".version.") {
            return .oneTime
        } else if productIdentifier.contains(".donation.") {
            return .other
        } else {
            assertionFailure("Should not be here")
            return .other
        }
    }

    public var premiumSupportDurationAfterExpiry: TimeInterval {
        switch self {
        case .version88,
             .version96,
             .version99,
             .version120,
             .version139,
             .version154,
             .version166:
            return 1 * .year
        case .betaForever,
             .forever,
             .forever2:
            return 0
        case .montlySubscription,
             .yearlySubscription:
            return 0
        case .donationSmall,
             .donationMedium,
             .donationLarge:
            assertionFailure("Premium support is not applicable to donations")
            return 0
        }
    }
}

public enum PurchaseOutcome {
    case success
    case pending
    case cancelled
}

public final class PremiumManager {
    public static let shared = PremiumManager()

#if DEBUG
    private let gracePeriod: TimeInterval = 1 * .minute

    private static let lapsePeriod: TimeInterval = 2 * .minute
#else
    private let gracePeriod: TimeInterval = 2 * .day
    private static let lapsePeriod: TimeInterval = 2 * .day
#endif

    private var purchaseHistory = PurchaseHistory.empty

    public var isTrialAvailable: Bool { return !purchaseHistory.containsTrial }

    public var fallbackDate: Date? { return purchaseHistory.premiumFallbackDate }

    public enum Status {
        case initialGracePeriod
        case subscribed
        case lapsed
        case fallback
        case free
    }

    public var status: Status = .initialGracePeriod

    public static let statusUpdateNotification =
        Notification.Name("com.keepassium.premiumManager.statusUpdated")

    fileprivate func notifyStatusChanged() {
        NotificationCenter.default.post(name: PremiumManager.statusUpdateNotification, object: self)
    }

    public let usageMonitor = UsageMonitor()

    private var protectedDataObserver: NSObjectProtocol?

    private init() {
        loadStoredPurchaseHistory(allowSubscriptionExpiration: true)

        protectedDataObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.protectedDataDidBecomeAvailableNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.protectedDataDidBecomeAvailable()
        }
    }

    private func protectedDataDidBecomeAvailable() {
        Diag.debug("Reloading purchase history")
        loadStoredPurchaseHistory(allowSubscriptionExpiration: false)

        guard AppGroup.isMainApp else { return }
        Task { [weak self] in
            await self?.refreshPurchaseHistoryFromAppStore()
        }
    }

    public func updateStatus() {
        updateStatus(allowSubscriptionExpiration: false)
    }

    private func updateStatus(allowSubscriptionExpiration: Bool) {
        if !allowSubscriptionExpiration && status == .subscribed {
            return
        }

        let previousStatus = status
        status = Self._getStatus(purchaseHistory, on: Date.now, remainingGracePeriod: gracePeriodRemaining)

        if status != previousStatus {
            Diag.info("Premium status has changed [was: \(previousStatus), now: \(status)]")
            notifyStatusChanged()
        }
    }

    internal static func _getStatus(
        _ purchaseHistory: PurchaseHistory,
        on date: Date,
        remainingGracePeriod: TimeInterval = 0
    ) -> Status {
        if let expiryDate = purchaseHistory.latestPremiumExpiryDate {
            if expiryDate > date {
                return .subscribed
            }
            if date.timeIntervalSince(expiryDate) < lapsePeriod {
                return .lapsed
            }
            if purchaseHistory.premiumFallbackDate != nil {
                return .fallback
            }
        } else {
            if remainingGracePeriod > 0 {
                return .initialGracePeriod
            }
        }
        return .free
    }

    public func getPurchaseHistory() -> PurchaseHistory {
        return purchaseHistory
    }

    private func loadStoredPurchaseHistory(allowSubscriptionExpiration: Bool = false) {
        guard Keychain.shared.isDataAvailable() else {
            Diag.warning("Keychain is locked, deferring reload")
            return
        }
        do {
            let savedHistory = try Keychain.shared.getPurchaseHistory()
            applyPurchaseHistory(
                savedHistory ?? PurchaseHistory.empty,
                allowSubscriptionExpiration: allowSubscriptionExpiration
            )
        } catch {
            Diag.error("Failed to load purchase history [message: \(error.localizedDescription)]")
        }
    }

    private func refreshPurchaseHistoryFromAppStore(allowSubscriptionExpiration: Bool = false) async {
        guard AppGroup.isMainApp else {
            loadStoredPurchaseHistory(allowSubscriptionExpiration: allowSubscriptionExpiration)
            return
        }
        guard Keychain.shared.isDataAvailable() else {
            Diag.warning("Keychain is locked, deferring refresh")
            return
        }

        var storedHistory: PurchaseHistory?
        do {
            storedHistory = try Keychain.shared.getPurchaseHistory()
        } catch {
            Diag.error("Failed to load purchase history [message: \(error.localizedDescription)]")
        }

        let newHistory: PurchaseHistory
        if let freshHistory = await ReceiptAnalyzer().loadPurchaseHistory() {
            newHistory = freshHistory.merged(withStored: storedHistory)
        } else if let storedHistory, storedHistory != PurchaseHistory.empty {
            Diag.warning("App Store returned no transactions, keeping the cached purchase history")
            newHistory = storedHistory
        } else {
            newHistory = PurchaseHistory.empty
        }

        do {
            try Keychain.shared.setPurchaseHistory(newHistory)
        } catch {
            Diag.error("Failed to save purchase history [message: \(error.localizedDescription)]")
        }
        await MainActor.run {
            applyPurchaseHistory(newHistory, allowSubscriptionExpiration: allowSubscriptionExpiration)
        }
    }

    private func applyPurchaseHistory(
        _ newHistory: PurchaseHistory,
        allowSubscriptionExpiration: Bool
    ) {
        guard newHistory != purchaseHistory else {
            return
        }
        purchaseHistory = newHistory
        Diag.info("Purchase history updated")
        updateStatus(allowSubscriptionExpiration: allowSubscriptionExpiration)
    }

    public func isPremiumSupportAvailable() -> Bool {
        guard let premiumSupportExpiryDate = purchaseHistory.premiumSupportExpiryDate else {
            return false
        }
        let timeLeft = premiumSupportExpiryDate.timeIntervalSinceNow
        return timeLeft > 0
    }

    public func isAvailable(feature: PremiumFeature) -> Bool {
        return feature.isAvailable(in: status, fallbackDate: fallbackDate)
    }

    public var gracePeriodRemaining: TimeInterval {
        let firstLaunchTimestamp = Settings.current.firstLaunchTimestamp
        let timeSinceFirstLaunch = Date.now.timeIntervalSince(firstLaunchTimestamp)
        if timeSinceFirstLaunch < 0 {
            Diag.info("Time travel detected")
            return 0.0
        }
        let timeLeft = gracePeriod - timeSinceFirstLaunch
        return timeLeft
    }

    private let purchaseableProducts: [InAppProduct.Kind: [InAppProduct]] = [
        .premium: [
            .forever2,
            .montlySubscription,
            .yearlySubscription,
            .version166,
        ],
        .donation: [
            .donationSmall,
            .donationMedium,
            .donationLarge,
        ]
    ]

    public func getAvailableProducts(ofKind kind: InAppProduct.Kind) async throws -> [Product] {
        let productsToRequest = purchaseableProducts[kind] ?? []
        let productIDsToRequest = productsToRequest.map { $0.rawValue }
        do {
            let products = try await Product.products(for: productIDsToRequest)
            Diag.debug("Received list of in-app purchases")
            return products
        } catch {
            Diag.warning("Failed to acquire list of in-app purchases [message: \(error.localizedDescription)]")
            throw error
        }
    }

    private var transactionUpdatesTask: Task<Void, Never>?
    private var purchaseIntentsTask: Task<Void, Never>?

    public func startObservingTransactions() {
        switch BusinessModel.type {
        case .freemium:
            Task { [weak self] in
                await self?.refreshPurchaseHistoryFromAppStore(allowSubscriptionExpiration: false)
            }
        case .prepaid:
            break
        }

        assert(transactionUpdatesTask == nil, "Transaction listeners are already active")
        transactionUpdatesTask = Task { [weak self] in
            for await verificationResult in Transaction.updates {
                await self?.processTransactionUpdate(verificationResult)
            }
        }
        purchaseIntentsTask = Task { [weak self] in
            for await purchaseIntent in PurchaseIntent.intents {
                guard let self else { return }
                Diag.info("Continuing App Store-initiated purchase [product: \(purchaseIntent.product.id)]")
                do {
                    _ = try await self.purchase(purchaseIntent.product)
                } catch {
                    Diag.error("App Store-initiated purchase failed [message: \(error.localizedDescription)]")
                }
            }
        }
        Task { [weak self] in
            await self?.refreshPurchaseHistoryFromAppStore(allowSubscriptionExpiration: true)
        }
    }

    public func finishObservingTransactions() {
        transactionUpdatesTask?.cancel()
        transactionUpdatesTask = nil
        purchaseIntentsTask?.cancel()
        purchaseIntentsTask = nil
    }

    public func purchase(_ product: Product) async throws -> PurchaseOutcome {
        Diag.info("Starting purchase [product: \(product.id)]")
        let purchaseResult = try await product.purchase()
        switch purchaseResult {
        case .success(let verificationResult):
            return try await processPurchaseResult(verificationResult)
        case .pending:
            Diag.info("Purchase is waiting for approval")
            return .pending
        case .userCancelled:
            Diag.info("IAP cancelled by the user")
            return .cancelled
        @unknown default:
            Diag.warning("Unknown purchase result")
            assertionFailure()
            return .cancelled
        }
    }

    private func processPurchaseResult(
        _ verificationResult: VerificationResult<Transaction>
    ) async throws -> PurchaseOutcome {
        switch verificationResult {
        case .verified(let transaction):
            Diag.info("IAP purchase update [date: \(transaction.purchaseDate), product: \(transaction.productID)]")
            if InAppProduct(rawValue: transaction.productID) == nil {
                Diag.error("IAP with unrecognized product ID [id: \(transaction.productID)]")
                assertionFailure()
            }
            await refreshPurchaseHistoryFromAppStore()
            await transaction.finish()
            return .success
        case let .unverified(transaction, verificationError):
            Diag.error("Skipping transaction [product: \(transaction.productID), message: \(verificationError.localizedDescription)]")
            throw verificationError
        }
    }

    private func processTransactionUpdate(
        _ verificationResult: VerificationResult<Transaction>
    ) async {
        switch verificationResult {
        case .verified(let transaction):
            Diag.info("IAP transaction update [product: \(transaction.productID)]")
            await refreshPurchaseHistoryFromAppStore()
            await transaction.finish()
        case .unverified(let transaction, let verificationError):
            Diag.warning("Skipping transaction [product: \(transaction.productID), message: \(verificationError.localizedDescription)]")
        }
    }

    public func restorePurchases() async throws {
        Diag.info("Starting to restore purchases")
        try await AppStore.sync()
        await ReceiptAnalyzer.logPurchaseHistory()
        Diag.debug("Finished restoring purchases")
        await refreshPurchaseHistoryFromAppStore()
    }
}
