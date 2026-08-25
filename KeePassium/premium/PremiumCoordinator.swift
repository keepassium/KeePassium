//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
// 
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import KeePassiumLib
import StoreKit
import UIKit

class PremiumCoordinator: BaseCoordinator {
    public static let desiredModalPresentationStyle = UIModalPresentationStyle.pageSheet

    private let premiumManager: PremiumManager
    private let planPicker: PricingPlanPickerVC

    private var availablePricingPlans = [PricingPlan]()
    private var isProductsRefreshed: Bool = false
    private var hadSubscriptionBeforePurchase = false

    override init(router: NavigationRouter) {
        planPicker = PricingPlanPickerVC.create()
        self.premiumManager = PremiumManager.shared
        super.init(router: router)
        planPicker.delegate = self
    }

    override func start() {
        super.start()
        start(tryRestoringPurchasesFirst: false)
    }

    func start(tryRestoringPurchasesFirst: Bool) {
        _pushInitialViewController(planPicker, animated: true)

        planPicker.isPurchaseEnabled = false

        if tryRestoringPurchasesFirst {
            restorePurchases()
        } else {
            refreshAvailableProducts()
        }
    }

    public func stop(completion: (() -> Void)?) {
        _router.pop(viewController: planPicker, animated: true, completion: completion)
    }

    fileprivate func restorePurchases() {
        setPurchasing(true)
        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                Watchdog.shared.ignoreMinimizationOnce()
                try await premiumManager.restorePurchases()
                onPurchaseRestoringFinish()
            } catch StoreKitError.userCancelled {
                setPurchasing(false)
            } catch {
                planPicker.showErrorAlert(error)
                setPurchasing(false)
            }
        }
    }

    fileprivate func refreshAvailableProducts() {
        Task { @MainActor [weak self] in
            guard let self else { return }
            defer {
                planPicker.isPurchaseEnabled = true
            }
            do {
                let products = try await premiumManager.getAvailableProducts(ofKind: .premium)
                guard products.count > 0 else {
                    planPicker.showMessage(LString.errorNoPurchasesAvailable)
                    return
                }
                var availablePlans = products.compactMap { product in
                    return PricingPlanFactory.make(for: product)
                }
                availablePlans.append(FreePricingPlan())
                isProductsRefreshed = true
                availablePricingPlans = availablePlans
                planPicker.refresh(animated: true)
                planPicker.scrollToDefaultPlan(animated: false)
            } catch {
                planPicker.showMessage(error.localizedDescription)
            }
        }
    }

    func setPurchasing(_ isPurchasing: Bool) {
        planPicker.setPurchasing(isPurchasing)
    }
}

extension PremiumCoordinator: PricingPlanPickerDelegate {
    func getAvailablePlans() -> [PricingPlan] {
        return availablePricingPlans
    }

    func didPressBuy(product: Product, in viewController: PricingPlanPickerVC) {
        startPurchase(product)
    }

    func didPressCancel(in viewController: PricingPlanPickerVC) {
        stop(completion: nil)
    }

    func didPressRestorePurchases(in viewController: PricingPlanPickerVC) {
        setPurchasing(true)
        restorePurchases()
    }

    func didPressHelpLink(url: URL, at popoverAnchor: PopoverAnchor, in viewController: PricingPlanPickerVC) {
        assert(childCoordinators.isEmpty)
        URLOpener(viewController).open(url: url)
    }
}

extension PremiumCoordinator {
    private func startPurchase(_ product: Product) {
        planPicker.showMessage(LString.statusPurchasing)
        setPurchasing(true)

        let purchaseHistory = premiumManager.getPurchaseHistory()
        if let latestPremiumProduct = purchaseHistory.latestPremiumProduct,
           latestPremiumProduct.isSubscription,
           let subscriptionExpiryDate = purchaseHistory.latestPremiumExpiryDate
        {
            let isActiveSubscription = subscriptionExpiryDate.timeIntervalSinceNow > 0
            hadSubscriptionBeforePurchase = isActiveSubscription
        } else {
            hadSubscriptionBeforePurchase = false
        }

        Watchdog.shared.ignoreMinimizationOnce()

        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let outcome = try await premiumManager.purchase(product)
                switch outcome {
                case .success:
                    onPurchaseSuccess(product)
                case .pending:
                    setPurchasing(false)
                    planPicker.showMessage(LString.statusDeferredPurchase)
                case .cancelled:
                    setPurchasing(false)
                }
            } catch {
                planPicker.showErrorAlert(error)
                setPurchasing(false)
            }
        }
    }

    private func onPurchaseSuccess(_ product: Product) {
        setPurchasing(false)

        Watchdog.shared.ignoreMinimizationOnce()

        let isSubscription = InAppProduct(rawValue: product.id)?.isSubscription ?? false
        if hadSubscriptionBeforePurchase && !isSubscription {
            showOngoingSubscriptionReminderAndDismiss()
        } else {
            stop(completion: {
                StoreReviewSuggester.maybeShowAppReview(
                    appVersion: AppInfo.version,
                    occasion: .didPurchasePremium,
                    presenter: UIApplication.shared.currentActiveScene
                )
            })
        }
    }

    private func onPurchaseRestoringFinish() {
        setPurchasing(false)
        switch premiumManager.status {
        case .subscribed,
             .fallback:
            showRestoreConfirmation()
        default:
            if !isProductsRefreshed {
                refreshAvailableProducts()
            }
            planPicker.showNotification(LString.errorNoPreviousPurchaseToRestore)
        }
    }

    private func showOngoingSubscriptionReminderAndDismiss() {
        let ongoingSubscriptionAlert = UIAlertController(
            title: LString.titlePurchaseSuccess,
            message: LString.messageCancelOldSubscriptions,
            preferredStyle: .alert
        )
        ongoingSubscriptionAlert.addAction(
            title: LString.actionManageSubscriptions,
            style: .default,
            handler: { _ in
                AppStoreHelper.openSubscriptionManagement()
            }
        )
        ongoingSubscriptionAlert.addAction(
            title: LString.actionDismiss,
            style: .cancel,
            handler: { [weak self] _ in
                self?.stop(completion: nil)
            }
        )
        planPicker.present(ongoingSubscriptionAlert, animated: true, completion: nil)
    }

    private func showRestoreConfirmation() {
        let successAlert = UIAlertController(
            title: LString.titlePurchaseRestored,
            message: LString.purchaseRestored,
            preferredStyle: .alert)
        let okAction = UIAlertAction(title: LString.actionOK, style: .default) { [weak self] _ in
            self?.stop(completion: nil)
        }
        successAlert.addAction(okAction)
        planPicker.present(successAlert, animated: true, completion: nil)
    }
}

extension PremiumCoordinator: UIAdaptivePresentationControllerDelegate {
    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        didPressCancel(in: planPicker)
    }
}
