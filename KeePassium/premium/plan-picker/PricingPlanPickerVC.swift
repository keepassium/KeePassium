//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import StoreKit
import UIKit

final class PricingPlanPickerVC: UIViewController {
    typealias DataSource = UICollectionViewDiffableDataSource<Section, Item>
    typealias Snapshot = NSDiffableDataSourceSnapshot<Section, Item>

    protocol Delegate: AnyObject {
        func getAvailablePlans() -> [PricingPlan]
        func didPressCancel(in viewController: PricingPlanPickerVC)
        func didPressRestorePurchases(in viewController: PricingPlanPickerVC)
        func didPressBuy(product: Product, in viewController: PricingPlanPickerVC)
        func didPressLearnMore(kind: PremiumInfoSheetVC.Kind, in viewController: PricingPlanPickerVC)
    }

    enum Section: Hashable {
        case hero
        case benefits
        case plan(productID: String)
        case purchase
        case footer
    }

    enum Item: Hashable {
        case hero
        case benefit(index: Int)
        case benefitsToggle
        case plan(productID: String)
        case status
        case cta
        case restore
        case footer
    }

    enum Status: Equatable {
        case idle(message: String)
        case fetching
        case purchasing
        case restoringPurchases
    }

    weak var delegate: Delegate?

    private let benefitsVisibleByDefault = 3

    internal var _collectionView: UICollectionView!
    internal var _dataSource: DataSource!

    internal var _plans = [PricingPlan]()
    internal var _selectedPlanID: String?
    internal var _areBenefitsExpanded = false
    internal var _status: Status?
    internal var _statusText: String?
    internal var _isPurchaseEnabled: Bool {
        switch _status {
        case .fetching, .purchasing, .restoringPurchases:
            return false
        case .idle, nil:
            return true
        }
    }

    override var canBecomeFirstResponder: Bool { true }
    override var preferredFocusEnvironments: [any UIFocusEnvironment] {
        guard let cell = _getSelectedPlanCell() else { return [] }
        return [cell]
    }

    init() {
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        title = LString.premiumScreenTitle
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationItem.largeTitleDisplayMode = .always
        view.backgroundColor = .systemBackground
        _setupCollectionView()
        _setupDataSource()
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            systemItem: .close,
            primaryAction: UIAction { [weak self] _ in
                guard let self else { return }
                delegate?.didPressCancel(in: self)
            }
        )
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refresh(animated: animated)
    }

    public func refresh(animated: Bool) {
        guard isViewLoaded else { return }
        _plans = (delegate?.getAvailablePlans() ?? []).sorted(by: PricingPlan.isOrderedBefore)
        if _selectedPlan == nil {
            _selectedPlanID = _defaultPlan?.productID
        }
        _applySnapshot(animated: animated)
    }

    public func selectDefaultPlan(animated: Bool) {
        guard let defaultPlanID = _defaultPlan?.productID else { return }
        _selectedPlanID = defaultPlanID
        _applySnapshot(animated: animated)
    }

    public func setStatus(_ status: Status?) {
        _status = status
        switch status {
        case .idle(let message):
            _statusText = message
        case .fetching:
            _statusText = LString.statusContactingAppStore
        case .purchasing:
            _statusText = LString.statusPurchasing
        case .restoringPurchases:
            _statusText = LString.statusContactingAppStore
        case .none:
            _statusText = nil
        }
        _applySnapshot(animated: true)
    }

    func restoreVoiceOverFocusToLearnMore() {
        DispatchQueue.main.async { [weak self] in
            guard let self,
                  let cell = _getSelectedPlanCell(),
                  let learnMoreElement = cell.accessibilityLearnMoreElement
            else {
                UIAccessibility.post(notification: .layoutChanged, argument: nil)
                return
            }
            UIAccessibility.post(notification: .layoutChanged, argument: learnMoreElement)
        }
    }

    internal func _applySnapshot(animated: Bool) {
        guard isViewLoaded else { return }

        var snapshot = Snapshot()
        snapshot.appendSections([.hero, .benefits])
        snapshot.appendItems([.hero], toSection: .hero)

        let benefitCount = _areBenefitsExpanded ? PricingPlanBenefit.all.count : benefitsVisibleByDefault
        let benefitItems = (0..<benefitCount).map { Item.benefit(index: $0) }
        snapshot.appendItems(benefitItems, toSection: .benefits)
        if PricingPlanBenefit.all.count > benefitsVisibleByDefault {
            snapshot.appendItems([.benefitsToggle], toSection: .benefits)
        }

        if _plans.count > 0 {
            for plan in _plans {
                guard let productID = plan.productID else {
                    assertionFailure("Paid plan must have a product")
                    continue
                }
                let planSection = Section.plan(productID: productID)
                snapshot.appendSections([planSection])
                snapshot.appendItems([.plan(productID: productID)], toSection: planSection)
            }
        }

        snapshot.appendSections([.purchase])
        if _statusText != nil {
            snapshot.appendItems([.status], toSection: .purchase)
        }
        snapshot.appendItems([.cta, .restore], toSection: .purchase)

        snapshot.appendSections([.footer])
        snapshot.appendItems([.footer], toSection: .footer)

        let existingItems = Set(_dataSource.snapshot().itemIdentifiers)
        let staleItems = snapshot.itemIdentifiers.filter { item in
            switch item {
            case .hero, .benefit:
                return false
            default:
                return existingItems.contains(item)
            }
        }
        snapshot.reconfigureItems(staleItems)

        _dataSource.apply(snapshot, animatingDifferences: animated)

        if let _selectedPlanID,
           let indexPath = _dataSource.indexPath(for: .plan(productID: _selectedPlanID))
        {
            _collectionView.selectItem(at: indexPath, animated: false, scrollPosition: [])
        }
    }

    internal var _defaultPlan: PricingPlan? {
        return _plans.first(where: { $0.isDefault }) ?? _plans.first
    }

    internal var _selectedPlan: PricingPlan? {
        guard let _selectedPlanID else { return nil }
        return _plans.first(where: { $0.productID == _selectedPlanID })
    }

    internal func _getBanner(forPlan plan: PricingPlan) -> PremiumBanner? {
        switch plan.planKind {
        case .subscription:
            return .rentToOwn
        case .versionPurchase:
            return .versionPurchase
        case .forever, nil:
            return nil
        }
    }

    internal func _setSelectedPlan(productID: String, animated: Bool) {
        guard _selectedPlanID != productID else { return }
        _selectedPlanID = productID
        _applySnapshot(animated: animated)

        DispatchQueue.main.async { [weak self] in
            guard let cell = self?._getSelectedPlanCell()
            else {
                UIAccessibility.post(notification: .layoutChanged, argument: nil)
                return
            }
            UIAccessibility.post(
                notification: .layoutChanged,
                argument: cell.accessibilityPreferredElementAfterExpansion)
        }
    }

    private func _getSelectedPlanCell() -> PremiumPlanCell? {
        guard let _selectedPlanID,
              let indexPath = _dataSource.indexPath(for: .plan(productID: _selectedPlanID))
        else {
            return nil
        }
        return _collectionView.cellForItem(at: indexPath) as? PremiumPlanCell
    }

    internal func _didPressBuy() {
        guard let product = _selectedPlan?.product else {
            assertionFailure("Tried to buy a non-purchasable plan")
            return
        }
        delegate?.didPressBuy(product: product, in: self)
    }

    internal func _didPressLearnMore(banner: PremiumBanner) {
        switch banner {
        case .rentToOwn:
            delegate?.didPressLearnMore(kind: .rentToOwn, in: self)
        case .versionPurchase:
            delegate?.didPressLearnMore(kind: .versionPurchase, in: self)
        }
    }

    internal func _didPressRestorePurchases() {
        delegate?.didPressRestorePurchases(in: self)
    }

    internal func _didPressTerms() {
        URLOpener(self).open(url: URL.AppHelp.termsAndConditions)
    }

    internal func _didPressPrivacyPolicy() {
        URLOpener(self).open(url: URL.AppHelp.currentPrivacyPolicy)
    }
}

extension PricingPlan {
    var productID: String? {
        return product?.id
    }

    static func isOrderedBefore(_ lhs: PricingPlan, _ rhs: PricingPlan) -> Bool {
        if lhs.isDefault != rhs.isDefault {
            return lhs.isDefault
        }
        switch (lhs.planKind, rhs.planKind) {
        case (.subscription, .subscription),
             (.versionPurchase, .versionPurchase),
             (.forever, .forever),
             (.forever, nil),
             (nil, .forever),
             (nil, nil):
            return lhs.price < rhs.price
        case (.subscription, _),
             (.versionPurchase, .forever),
             (.versionPurchase, nil):
            return true
        default:
            return false
        }
    }
}
