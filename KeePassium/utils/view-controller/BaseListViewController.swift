//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import UIKit

class BaseListViewController<Section: ListSection, Item: Hashable>:
    UIViewController,
    UICollectionViewDelegate,
    Refreshable
{
    typealias DataSource = UICollectionViewDiffableDataSource<Section, Item>

    internal var _collectionView: UICollectionView!
    internal var _dataSource: DataSource!

    internal var _basicCellRegistration: UICollectionView.CellRegistration<BasicCell, BasicCell.Config>!
    internal var _toggleCellRegistration: UICollectionView.CellRegistration<ToggleCell, ToggleCell.Config>!
    internal var _pickerCellRegistration: UICollectionView.CellRegistration<PickerCell, PickerCell.Config>!
    internal var _buttonCellRegistration: UICollectionView.CellRegistration<ButtonCell, ButtonCell.Config>!

    init() {
        super.init(nibName: nil, bundle: nil)
        view.backgroundColor = .systemGroupedBackground
        _setupCollectionView()
        _setupDataSource()
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refresh()
    }

    func refresh() {
        fatalError("Subclass must override refresh()")
    }

    internal func _setupCollectionView() {
        _collectionView = _makeCollectionView(layout: _makeLayout())
        _collectionView.delegate = self
        _collectionView.preservesSuperviewLayoutMargins = true
        view.addSubview(_collectionView)

        _collectionView.translatesAutoresizingMaskIntoConstraints = false
        view.keyboardLayoutGuide.usesBottomSafeArea = false
        NSLayoutConstraint.activate([
            _collectionView.topAnchor.constraint(equalTo: view.topAnchor),
            _collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            _collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            _collectionView.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),
        ])
        _collectionView.alwaysBounceVertical = false
        _collectionView.allowsFocus = true
        _collectionView.allowsSelection = false
    }

    internal func _makeCollectionView(layout: UICollectionViewLayout) -> UICollectionView {
        return UICollectionView(frame: .zero, collectionViewLayout: layout)
    }

    internal func _makeLayout() -> UICollectionViewLayout {
        var layoutConfig = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
        layoutConfig.headerMode = .supplementary
        layoutConfig.footerMode = .supplementary
        return UICollectionViewCompositionalLayout.list(using: layoutConfig)
    }

    internal func _setupDataSource() {
        _basicCellRegistration = BasicCell.makeRegistration()
        _toggleCellRegistration = ToggleCell.makeRegistration()
        _pickerCellRegistration = PickerCell.makeRegistration()
        _buttonCellRegistration = ButtonCell.makeRegistration()

        _dataSource = DataSource(collectionView: _collectionView) { [weak self] cv, indexPath, item in
            self?._dequeueCell(for: item, at: indexPath, in: cv)
        }
        _dataSource.supplementaryViewProvider = _makeDefaultSupplementaryViewProvider()
    }

    internal func _dequeueCell(
        for item: Item,
        at indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell? {
        fatalError("Subclass must override _dequeueCell(for:at:in:)")
    }

    internal func _makeDefaultSupplementaryViewProvider() -> DataSource.SupplementaryViewProvider {
        let headerReg = _makeSectionHeaderRegistration()
        let footerReg = _makeSectionFooterRegistration()
        return { collectionView, kind, indexPath in
            switch kind {
            case UICollectionView.elementKindSectionHeader:
                return collectionView.dequeueConfiguredReusableSupplementary(
                    using: headerReg,
                    for: indexPath
                )
            case UICollectionView.elementKindSectionFooter:
                return collectionView.dequeueConfiguredReusableSupplementary(
                    using: footerReg,
                    for: indexPath
                )
            default:
                return nil
            }
        }
    }

    internal func _makeSectionHeaderRegistration()
        -> UICollectionView.SupplementaryRegistration<UICollectionViewListCell>
    {
        return UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { [weak self] view, _, indexPath in
            var content = view.defaultContentConfiguration()
            let headerText = self?._dataSource.sectionIdentifier(for: indexPath.section)?.header
            content.text = headerText
            view.contentConfiguration = content
            if headerText?.isEmpty ?? true {
                view.accessibilityTraits.remove(.header)
            } else {
                view.accessibilityTraits.insert(.header)
            }
        }
    }

    internal func _makeSectionFooterRegistration()
        -> UICollectionView.SupplementaryRegistration<UICollectionViewListCell>
    {
        return UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionFooter
        ) { [weak self] view, _, indexPath in
            var content = view.defaultContentConfiguration()
            content.text = self?._dataSource.sectionIdentifier(for: indexPath.section)?.footer
            view.contentConfiguration = content
        }
    }

    @objc func collectionView(
        _ collectionView: UICollectionView,
        shouldSelectItemAt indexPath: IndexPath
    ) -> Bool {
        return true
    }

    @objc func collectionView(
        _ collectionView: UICollectionView,
        canPerformPrimaryActionForItemAt indexPath: IndexPath
    ) -> Bool {
        return !collectionView.isEditing
    }

    @objc func collectionView(
        _ collectionView: UICollectionView,
        didSelectItemAt indexPath: IndexPath
    ) {
    }

    @objc func collectionView(
        _ collectionView: UICollectionView,
        didDeselectItemAt indexPath: IndexPath
    ) {
    }

    @objc func collectionView(
        _ collectionView: UICollectionView,
        contextMenuConfigurationForItemAt indexPath: IndexPath,
        point: CGPoint
    ) -> UIContextMenuConfiguration? {
        return nil
    }

    @objc func collectionView(
        _ collectionView: UICollectionView,
        canFocusItemAt indexPath: IndexPath
    ) -> Bool {
        return true
    }

    @objc func collectionView(
        _ collectionView: UICollectionView,
        shouldHighlightItemAt indexPath: IndexPath
    ) -> Bool {
        return (collectionView.cellForItem(at: indexPath) as? InteractiveCell)?
            .canBeHighlighted ?? false
    }

    @objc func collectionView(
        _ collectionView: UICollectionView,
        performPrimaryActionForItemAt indexPath: IndexPath
    ) {
        Watchdog.shared.restart()
        let cell = collectionView.cellForItem(at: indexPath)
        (cell as? InteractiveCell)?.performPrimaryAction()
    }

    @objc func collectionView(
        _ collectionView: UICollectionView,
        didUpdateFocusIn context: UICollectionViewFocusUpdateContext,
        with coordinator: UIFocusAnimationCoordinator
    ) {
        Watchdog.shared.restart()
    }

    @discardableResult
    internal func _moveAccessibilityFocus(
        to item: Item,
        notification: UIAccessibility.Notification = .layoutChanged
    ) -> Bool {
        _collectionView.layoutIfNeeded()
        guard let indexPath = _dataSource.indexPath(for: item),
              let cell = _collectionView.cellForItem(at: indexPath)
        else {
            return false
        }
        DispatchQueue.main.async {
            UIAccessibility.post(notification: notification, argument: cell)
        }
        return true
    }
}
