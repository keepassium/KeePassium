//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import StoreKit

public struct TransactionPurchaseInfo: PurchaseInfo {
    public let productIdentifier: String
    public let purchaseDate: Date
    public let subscriptionExpirationDate: Date?
    public let cancellationDate: Date?
    public let subscriptionTrialPeriod: Bool
    public let subscriptionIntroductoryPricePeriod: Bool
    public let isRenewableSubscription: Bool

    init(transaction: Transaction) {
        productIdentifier = transaction.productID
        purchaseDate = transaction.purchaseDate
        subscriptionExpirationDate = transaction.expirationDate
        cancellationDate = transaction.revocationDate
        isRenewableSubscription = transaction.productType == .autoRenewable
        if #available(iOS 17.2, *) {
            let isIntroductoryOffer = transaction.offer?.type == .introductory
            let isFreeTrial = isIntroductoryOffer && transaction.offer?.paymentMode == .freeTrial
            subscriptionTrialPeriod = isFreeTrial
            subscriptionIntroductoryPricePeriod = isIntroductoryOffer && !isFreeTrial
        } else {
            subscriptionTrialPeriod = false
            subscriptionIntroductoryPricePeriod = transaction.offerType == .introductory
        }
    }
}

public struct TransactionHistory: PurchaseReceipt {
    public let purchases: [TransactionPurchaseInfo]

    public var autoRenewablePurchases: [TransactionPurchaseInfo] {
        return purchases.filter { $0.isRenewableSubscription }
    }

    public func filterPurchases(withProductIdentifier productIdentifier: String) -> [TransactionPurchaseInfo] {
        return purchases.filter { $0.productIdentifier == productIdentifier }
    }

    static func isTestEnvironment() async -> Bool {
        do {
            let verificationResult = try await AppTransaction.shared
            switch verificationResult {
            case .verified(let appTransaction),
                 .unverified(let appTransaction, _):
                switch appTransaction.environment {
                case .sandbox:
                    return true
                case .xcode:
                    return true
                default:
                    return false
                }
            }
        } catch {
            Diag.warning("Failed to get app transaction [message: \(error.localizedDescription)]")
            if AppGroup.isMainApp {
                return ProcessInfo.isTestFlightApp
            } else {
                return false
            }
        }
    }

    static func fetchAll() async -> TransactionHistory {
        var purchases = [TransactionPurchaseInfo]()
        for await verificationResult in Transaction.all {
            switch verificationResult {
            case .verified(let transaction):
                purchases.append(TransactionPurchaseInfo(transaction: transaction))
            case let .unverified(transaction, error):
                Diag.warning("Skipping unverified transaction [product: \(transaction.productID), message: \(error.localizedDescription)]")
            }
        }
        return TransactionHistory(purchases: purchases)
    }
}
