//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import KeePassiumLib
import StoreKit

final class TipBoxVC: BaseListViewController<TipBoxVC.Section, TipBoxVC.Item> {
    protocol Delegate: AnyObject {
        func didPressPurchase(product: Product, in viewController: TipBoxVC)
    }

    enum Section: ListSection {
        case description
        case buttons

        var header: String? { nil }
        var footer: String? { nil }
    }

    enum Item: Hashable {
        case description
        case tipButtons
        case status
        case thankYou
    }

    weak var delegate: Delegate?

    private var products = [Product]()
    private var isBusy = false
    private var statusText: String?
    private var isThankYouVisible = false

    private var textCellRegistration:
        UICollectionView.CellRegistration<TipBoxTextCell, TipBoxTextCell.Config>!
    private var buttonsCellRegistration:
        UICollectionView.CellRegistration<TipBoxButtonsCell, TipBoxButtonsCell.Config>!

    override init() {
        super.init()
        view.backgroundColor = .systemBackground
        navigationItem.title = LString.tipBoxTitle3
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        _moveAccessibilityFocus(to: .description)
    }

    override func _makeLayout() -> UICollectionViewLayout {
        var layoutConfig = UICollectionLayoutListConfiguration(appearance: .plain)
        layoutConfig.headerMode = .none
        layoutConfig.footerMode = .none
        layoutConfig.showsSeparators = false
        return UICollectionViewCompositionalLayout.list(using: layoutConfig)
    }

    override func _setupDataSource() {
        textCellRegistration = TipBoxTextCell.makeRegistration()
        buttonsCellRegistration = TipBoxButtonsCell.makeRegistration()
        super._setupDataSource()
    }

    override func refresh() {
        applySnapshot(animated: false)
    }

    private func applySnapshot(animated: Bool, completion: (() -> Void)? = nil) {
        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        snapshot.appendSection(.description)
        snapshot.appendItems([.description])
        snapshot.appendSection(.buttons)
        if isThankYouVisible {
            snapshot.appendItems([.thankYou])
        } else if products.count > 0 {
            snapshot.appendItems([.tipButtons])
        }
        if isBusy || statusText != nil {
            snapshot.appendItems([.status])
        }
        snapshot.reconfigureItems(snapshot.itemIdentifiers)
        _dataSource.apply(snapshot, animatingDifferences: animated, completion: completion)
    }

    public func setStatus(busy: Bool, text: String?, animated: Bool) {
        isBusy = busy
        statusText = text
        applySnapshot(animated: animated) { [weak self] in
            guard let self, statusText != nil else { return }
            _moveAccessibilityFocus(to: .status)
        }
    }

    public func setThankYouVisible(_ visible: Bool) {
        guard isThankYouVisible != visible else { return }
        isThankYouVisible = visible
        applySnapshot(animated: true)
        if visible {
            UIAccessibility.post(notification: .announcement, argument: LString.tipBoxThankYou)
        }
    }

    public func setProducts(_ products: [Product]) {
        self.products = products
        applySnapshot(animated: true)
    }

    override func _dequeueCell(
        for item: Item,
        at indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell? {
        let cv = collectionView
        switch item {
        case .description:
            let text = [LString.tipBoxDescription2, LString.tipBoxCallToAction2]
                .joined(separator: "\n")
            let config = TipBoxTextCell.Config(
                text: text,
                textStyle: .body,
                textColor: .primaryText,
                alignment: .natural
            )
            return cv.dequeueConfiguredReusableCell(using: textCellRegistration, for: indexPath, item: config)
        case .tipButtons:
            let config = TipBoxButtonsCell.Config(
                titles: products.map { $0.displayPrice },
                isEnabled: !isBusy,
                handler: { [weak self] index in
                    self?.didPressPurchaseButton(index: index)
                }
            )
            return cv.dequeueConfiguredReusableCell(using: buttonsCellRegistration, for: indexPath, item: config)
        case .status:
            let config = TipBoxTextCell.Config(
                text: statusText,
                textStyle: .callout,
                textColor: .auxiliaryText,
                alignment: .center,
                showsSpinner: isBusy
            )
            return cv.dequeueConfiguredReusableCell(using: textCellRegistration, for: indexPath, item: config)
        case .thankYou:
            let config = TipBoxTextCell.Config(
                text: LString.tipBoxThankYou,
                textStyle: .title1,
                textColor: .primaryText,
                alignment: .center
            )
            return cv.dequeueConfiguredReusableCell(using: textCellRegistration, for: indexPath, item: config)
        }
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        canFocusItemAt indexPath: IndexPath
    ) -> Bool {
        return false
    }

    private func didPressPurchaseButton(index: Int) {
        guard index < products.count else {
            Diag.warning("Unexpected product index, aborting")
            assertionFailure()
            return
        }
        guard !isBusy else {
            Diag.debug("Busy, ignoring purchase request")
            return
        }
        let selectedProduct = products[index]
        delegate?.didPressPurchase(product: selectedProduct, in: self)
    }
}
