//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import KeePassiumLib
import StoreKit

final class TipBoxCoordinator: BaseCoordinator {
    private let premiumManager: PremiumManager
    private let tipBoxVC: TipBoxVC
    private var availableProducts = [Product]()

    override init(router: NavigationRouter) {
        self.premiumManager = PremiumManager.shared
        tipBoxVC = TipBoxVC.instantiateFromStoryboard()
        super.init(router: router)
        tipBoxVC.delegate = self
    }

    override func start() {
        super.start()
        _pushInitialViewController(tipBoxVC, dismissButtonStyle: .close, animated: true)

        Diag.info(TipBox.getStatus())
        TipBox.registerTipBoxSeen()
    }

    private func refreshAvailableProducts() {
        tipBoxVC.setStatus(busy: true, text: LString.statusContactingAppStore, animated: true)
        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let products = try await premiumManager.getAvailableProducts(ofKind: .donation)
                showReceivedProducts(products)
            } catch {
                tipBoxVC.setStatus(busy: false, text: error.localizedDescription, animated: true)
            }
        }
    }

    private func showReceivedProducts(_ products: [Product]) {
        guard products.count > 0 else {
            tipBoxVC.setStatus(busy: false, text: LString.errorNoPurchasesAvailable, animated: true)
            return
        }
        let sortedProducts = products.sorted { $0.price < $1.price }
        tipBoxVC.setStatus(busy: false, text: nil, animated: true)
        tipBoxVC.setProducts(sortedProducts)
        availableProducts = sortedProducts
    }

    private func startPurchase(_ product: Product) {
        tipBoxVC.setStatus(busy: true, text: LString.statusContactingAppStore, animated: true)
        tipBoxVC.setThankYou(visible: false)

        Watchdog.shared.ignoreMinimizationOnce()

        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let outcome = try await premiumManager.purchase(product)
                switch outcome {
                case .success:
                    purchaseSucceeded(product)
                    return
                case .pending:
                    Diag.info("Purchase deferred")
                    tipBoxVC.setStatus(busy: false, text: LString.statusDeferredPurchase, animated: true)
                case .cancelled:
                    tipBoxVC.setStatus(busy: false, text: nil, animated: true)
                }
            } catch {
                Diag.error("Purchase failed [message: \(error.localizedDescription)]")
                tipBoxVC.showErrorAlert(error)
                tipBoxVC.setStatus(busy: false, text: nil, animated: true)
            }
            Watchdog.shared.endIgnoringMinimization()
        }
    }

    private func purchaseSucceeded(_ product: Product) {
        tipBoxVC.setStatus(busy: false, text: nil, animated: false)
        tipBoxVC.setThankYou(visible: true)

        Watchdog.shared.ignoreMinimizationOnce()

        TipBox.registerPurchase(
            amount: product.price,
            locale: product.priceFormatStyle.locale
        )
        Diag.info(TipBox.getStatus())
    }
}

extension TipBoxCoordinator: TipBoxDelegate {
    func didFinishLoading(_ viewController: TipBoxVC) {
        refreshAvailableProducts()
    }

    func didPressPurchase(product: Product, in viewController: TipBoxVC) {
        startPurchase(product)
    }
}
