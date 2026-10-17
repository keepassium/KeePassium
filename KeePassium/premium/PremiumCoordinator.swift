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
    public static let desiredModalPresentationStyle = UIModalPresentationStyle.formSheet

    private let premiumManager: PremiumManager
    private let planPicker: PricingPlanPickerVC

    private var availablePricingPlans = [PricingPlan]()
    private var isProductsRefreshed: Bool = false
    private var hadSubscriptionBeforePurchase = false

    override init(router: NavigationRouter) {
        planPicker = PricingPlanPickerVC()
        self.premiumManager = PremiumManager.shared
        super.init(router: router)
        planPicker.delegate = self
    }

    override func start() {
        super.start()
        _pushInitialViewController(planPicker, animated: true)

        planPicker.setStatus(.fetching)
        refreshAvailableProducts()
    }

    public func stop(completion: (() -> Void)?) {
        _router.pop(viewController: planPicker, animated: true, completion: completion)
    }

    fileprivate func refreshAvailableProducts() {
        planPicker.setStatus(.fetching)
        Task { @MainActor [weak self] in
            guard let self else { return }
            planPicker.setStatus(nil)
            do {
                let products = try await premiumManager.getAvailableProducts(ofKind: .premium)
                availablePricingPlans = products.compactMap { PricingPlanFactory.make(for: $0) }
                if availablePricingPlans.isEmpty {
                    planPicker.setStatus(.idle(message: LString.errorNoPurchasesAvailable))
                }
                isProductsRefreshed = true
                planPicker.refresh(animated: true)
                planPicker.selectDefaultPlan(animated: false)
            } catch {
                planPicker.setStatus(.idle(message: error.localizedDescription))
            }
        }
    }

    private func restorePurchases() {
        planPicker.setStatus(.restoringPurchases)
        Task { @MainActor [weak self] in
            guard let self else { return }
            planPicker.setStatus(nil)
            defer { Watchdog.shared.endIgnoringMinimization() }
            do {
                Watchdog.shared.ignoreMinimizationOnce()
                try await premiumManager.restorePurchases()
                onPurchaseRestoringFinish()
            } catch StoreKitError.userCancelled {
            } catch {
                planPicker.showErrorAlert(error)
            }
        }
    }
}

extension PremiumCoordinator: PricingPlanPickerVC.Delegate {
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
        restorePurchases()
    }

    func didPressLearnMore(kind: PremiumInfoSheetVC.Kind, in viewController: PricingPlanPickerVC) {
        let sheetVC = PremiumInfoSheetVC(kind: kind)
        _router.push(sheetVC, animated: true, onPop: { [weak viewController] in
            viewController?.restoreVoiceOverFocusToLearnMore()
        })
    }
}

extension PremiumCoordinator {
    private func startPurchase(_ product: Product) {
        planPicker.setStatus(.purchasing)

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
            planPicker.setStatus(nil)
            do {
                let outcome = try await premiumManager.purchase(product)
                switch outcome {
                case .success:
                    onPurchaseSuccess(product)
                    return
                case .pending:
                    planPicker.setStatus(.idle(message: LString.statusDeferredPurchase))
                case .cancelled:
                    break
                }
            } catch {
                planPicker.showErrorAlert(error)
            }
            Watchdog.shared.endIgnoringMinimization()
        }
    }

    private func onPurchaseSuccess(_ product: Product) {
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

    private func showRestoreConfirmation() {
        let successAlert = UIAlertController(
            title: LString.titlePurchaseRestored,
            message: LString.purchaseRestored,
            preferredStyle: .alert)
        successAlert.addAction(title: LString.actionOK) { [weak self] _ in
            self?.stop(completion: nil)
        }
        planPicker.present(successAlert, animated: true, completion: nil)
    }

    private func showOngoingSubscriptionReminderAndDismiss() {
        let ongoingSubscriptionAlert = UIAlertController(
            title: LString.titlePurchaseSuccess,
            message: LString.messageCancelOldSubscriptions,
            preferredStyle: .alert
        )
        ongoingSubscriptionAlert.addAction(
            title: LString.actionManageSubscriptions,
            preferred: true,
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
}

extension PremiumCoordinator: UIAdaptivePresentationControllerDelegate {
    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        didPressCancel(in: planPicker)
    }
}
