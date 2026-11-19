//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import KeePassiumLib
import UIKit

final class ItemIconPicker: BaseListViewController<ItemIconPicker.Section, ItemIconPicker.Item> {
    protocol Delegate: AnyObject {
        func didSelect(standardIcon iconID: IconID, in viewController: ItemIconPicker)
        func didSelect(customIcon uuid: UUID, in viewController: ItemIconPicker)
        func didPressImportFromFile(in viewController: ItemIconPicker, at popoverAnchor: PopoverAnchor)
        func didPressImportFromPhoto(in viewController: ItemIconPicker, at popoverAnchor: PopoverAnchor)
        func didDelete(customIcon uuid: UUID, in viewController: ItemIconPicker)
        func didPressDownloadIcon(in viewController: ItemIconPicker, at popoverAnchor: PopoverAnchor)
        func didPressDeleteUnusedIcons(in viewController: ItemIconPicker, at popoverAnchor: PopoverAnchor)
        func didPressDeleteAllIcons(in viewController: ItemIconPicker, at popoverAnchor: PopoverAnchor)
        func didPressDeleteIcons(
            icons uuids: Set<UUID>,
            in viewController: ItemIconPicker,
            at popoverAnchor: PopoverAnchor
        )
    }

    enum Section: ListSection {
        case standard
        case custom

        var header: String? {
            switch self {
            case .standard:
                return LString.itemIconPickerStandardIcons
            case .custom:
                return LString.itemIconPickerCustomIcons
            }
        }

        var footer: String? { nil }
    }

    enum Item: Hashable {
        case standard(IconID)
        case custom(UUID)
    }

    struct AllowedActions: OptionSet {
        let rawValue: Int
        static let photoImport   = AllowedActions(rawValue: 1 << 0)
        static let fileImport    = AllowedActions(rawValue: 1 << 1)
        static let download      = AllowedActions(rawValue: 1 << 2)
        static let delete        = AllowedActions(rawValue: 1 << 3)
        static let deleteUnused  = AllowedActions(rawValue: 1 << 4)
    }

    weak var delegate: Delegate?
    var customIcons = [CustomIcon2]()

    var allowedActions: AllowedActions = []

    private let standardIconSet: DatabaseIconSet = Settings.current.databaseIconSet

    private var selectedItem: Item?

    private var iconCellRegistration: UICollectionView.CellRegistration<ItemIconPickerCell, Item>!

    override init() {
        super.init()
        title = LString.itemIconPickerTitle
        _collectionView.allowsSelection = true
        _collectionView.allowsMultipleSelectionDuringEditing = true
        _collectionView.allowsMultipleSelection = true
        _collectionView.selectionFollowsFocus = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func _makeLayout() -> UICollectionViewLayout {
        let cellSize = ItemIconPickerCell.size
        let item = NSCollectionLayoutItem(layoutSize: NSCollectionLayoutSize(
            widthDimension: .absolute(cellSize),
            heightDimension: .absolute(cellSize)
        ))
        let group = NSCollectionLayoutGroup.horizontal(
            layoutSize: NSCollectionLayoutSize(
                widthDimension: .fractionalWidth(1.0),
                heightDimension: .absolute(cellSize)
            ),
            subitems: [item]
        )
        group.interItemSpacing = .fixed(8)

        let header = NSCollectionLayoutBoundarySupplementaryItem(
            layoutSize: NSCollectionLayoutSize(
                widthDimension: .fractionalWidth(1.0),
                heightDimension: .estimated(44)
            ),
            elementKind: UICollectionView.elementKindSectionHeader,
            alignment: .top
        )

        let section = NSCollectionLayoutSection(group: group)
        section.interGroupSpacing = 8
        section.contentInsetsReference = .layoutMargins
        section.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0)
        section.boundarySupplementaryItems = [header]
        return UICollectionViewCompositionalLayout(section: section)
    }

    override func _setupDataSource() {
        iconCellRegistration = UICollectionView.CellRegistration<ItemIconPickerCell, Item> {
            [weak self] cell, _, item in
            self?.configureCell(cell, with: item)
        }
        super._setupDataSource()
    }

    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)
        guard let selectedItem,
              let indexPath = _dataSource.indexPath(for: selectedItem)
                else {
            return
        }
        _collectionView.layoutIfNeeded()
        _collectionView.selectItem(at: indexPath, animated: false, scrollPosition: .centeredVertically)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        if let selectedItem,
           let selectedIndexPath = _dataSource.indexPath(for: selectedItem),
           let selectedCell = _collectionView.cellForItem(at: selectedIndexPath) as? ItemIconPickerCell
        {
            selectedCell.pulse()
        }
    }

    override func setEditing(_ editing: Bool, animated: Bool) {
        super.setEditing(editing, animated: animated)
        _collectionView.isEditing = editing
        if editing {
            deselectAll()
            updateToolbar()
        } else {
            deselectAll()
            refresh()
        }
    }

    override func collectionView(_ collectionView: UICollectionView, canFocusItemAt indexPath: IndexPath) -> Bool {
        return !isEditing
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        shouldHighlightItemAt indexPath: IndexPath
    ) -> Bool {
        guard let item = _dataSource.itemIdentifier(for: indexPath) else {
            return false
        }
        return isSelectable(item)
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        shouldSelectItemAt indexPath: IndexPath
    ) -> Bool {
        guard let item = _dataSource.itemIdentifier(for: indexPath) else {
            return false
        }
        return isSelectable(item)
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        canPerformPrimaryActionForItemAt indexPath: IndexPath
    ) -> Bool {
        return !isEditing
    }

    override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if isMultiSelecting {
            deselectStandardIcons()
        }
        updateToolbar()
    }

    override func collectionView(_ collectionView: UICollectionView, didDeselectItemAt indexPath: IndexPath) {
        updateToolbar()
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        contextMenuConfigurationForItemAt indexPath: IndexPath,
        point: CGPoint
    ) -> UIContextMenuConfiguration? {
        switch _dataSource.itemIdentifier(for: indexPath) {
        case let .custom(uuid):
            let deleteAction = ContextualAction(
                title: LString.actionDelete,
                imageName: .trash,
                style: .destructive,
                color: .destructiveTint,
                handler: { [weak self] in
                    guard let self else { return }
                    delegate?.didDelete(customIcon: uuid, in: self)
                }
            )
            return UIContextMenuConfiguration(actionProvider: { _ in
                UIMenu(children: [deleteAction.toMenuAction()])
            })
        default:
            return nil
        }
    }

    override func refresh() {
        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        snapshot.appendSections([.standard])
        snapshot.appendItems(IconID.all.map { Item.standard($0) })
        if customIcons.count > 0 {
            snapshot.appendSections([.custom])
            var uniqueUUIDs = Set<UUID>()
            for icon in customIcons where uniqueUUIDs.insert(icon.uuid).inserted {
                snapshot.appendItems([.custom(icon.uuid)])
            }
        }
        _dataSource.apply(snapshot, animatingDifferences: false)

        if !isMultiSelecting {
            deselectAll()
            if let selectedItem, let indexPath = _dataSource.indexPath(for: selectedItem) {
                _collectionView.selectItem(at: indexPath, animated: false, scrollPosition: [])
            }
        }
        updateToolbar()
    }

    override func _dequeueCell(
        for item: Item,
        at indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell? {
        return collectionView.dequeueConfiguredReusableCell(
            using: iconCellRegistration,
            for: indexPath,
            item: item
        )
    }

    private func configureCell(_ cell: ItemIconPickerCell, with item: Item) {
        cell.handler = { [weak self] in
            self?.didActivateItem(item)
        }
        if cell.iconItem == item {
            return
        }
        cell.iconItem = item
        cell.setIcon(nil)

        let iconData: ByteArray?
        switch item {
        case .standard:
            iconData = nil
        case .custom(let uuid):
            iconData = customIcons.first(where: { $0.uuid == uuid })?.data
        }
        DispatchQueue.global(qos: .userInitiated).async { [standardIconSet, weak cell] in
            let icon: UIImage?
            switch item {
            case .standard(let iconID):
                icon = standardIconSet.getIcon(iconID)
            case .custom:
                if let iconData {
                    icon = UIImage(data: iconData.asData)?.withGradientUnderlay()
                } else {
                    icon = nil
                }
            }
            DispatchQueue.main.async {
                guard let cell, cell.iconItem == item else { return }
                cell.setIcon(icon)
            }
        }
    }
}

extension ItemIconPicker {
    private var isMultiSelecting: Bool {
        let selectedCount = _collectionView.indexPathsForSelectedItems?.count ?? 0
        return isEditing || selectedCount > 1
    }

    private func isSelectable(_ item: Item) -> Bool {
        guard isMultiSelecting else {
            return true
        }

        switch item {
        case .custom:
            return true
        case .standard:
            return false
        }
    }

    private func deselectStandardIcons() {
        for indexPath in _collectionView.indexPathsForSelectedItems ?? [] {
            if case .standard = _dataSource.itemIdentifier(for: indexPath) {
                _collectionView.deselectItem(at: indexPath, animated: false)
            }
        }
    }
}

extension ItemIconPicker {
    override var keyCommands: [UIKeyCommand]? {
        let ownCommands = [
            UIKeyCommand(
                input: UIKeyCommand.inputEscape,
                modifierFlags: [],
                action: #selector(didPressEscape)
            ),
            UIKeyCommand(
                input: UIKeyCommand.inputDelete,
                modifierFlags: [],
                action: #selector(didPressDeleteKey)
            ),
        ]
        return (super.keyCommands ?? []) + ownCommands
    }

    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        switch action {
        case #selector(didPressEscape),
             #selector(didPressDeleteKey):
            return isMultiSelecting
        default:
            return super.canPerformAction(action, withSender: sender)
        }
    }

    @objc private func didPressEscape() {
        setEditing(false, animated: true)
    }

    @objc private func didPressDeleteKey() {
        let selectedCustomIcons = getSelectedCustomIcons()
        guard selectedCustomIcons.count > 0 else {
            return
        }
        delegate?.didPressDeleteIcons(
            icons: selectedCustomIcons,
            in: self,
            at: _collectionView.asPopoverAnchor
        )
    }
}

extension ItemIconPicker {
    private func setupImportIconButton() {
        guard allowedActions.contains(.photoImport) || allowedActions.contains(.fileImport) else {
            navigationItem.setRightBarButton(nil, animated: false)
            return
        }

        let importIconButton = UIBarButtonItem(systemItem: .add, primaryAction: nil, menu: nil)
        importIconButton.accessibilityLabel = LString.actionAddCustomIcon

        let importPhotoAction = UIAction(
            title: LString.actionChoosePhoto,
            image: .symbol(.photo),
            attributes: allowedActions.contains(.photoImport) ? [] : [.disabled],
        ) {
            [weak self, weak importIconButton] _ in
            guard let self, let importIconButton else { return }
            delegate?.didPressImportFromPhoto(in: self, at: importIconButton.asPopoverAnchor)
        }
        let importImageFileAction = UIAction(
            title: LString.actionChooseFile,
            image: .symbol(.folder),
            attributes: allowedActions.contains(.fileImport) ? [] : [.disabled],
        ) {
            [weak self, weak importIconButton] _ in
            guard let self, let importIconButton else { return }
            delegate?.didPressImportFromFile(in: self, at: importIconButton.asPopoverAnchor)
        }
        importIconButton.menu = UIMenu.make(children: [importImageFileAction, importPhotoAction])
        navigationItem.setRightBarButton(importIconButton, animated: false)
    }

    private func setupToolbar() {
        var items: [UIBarButtonItem] = []
        if allowedActions.contains(.download) {
            let downloadButton = UIBarButtonItem(
                title: LString.actionDownloadFavicon,
                style: .plain,
                target: self,
                action: #selector(didPressDownloadIcon))
            items.append(.flexibleSpace())
            items.append(downloadButton)
            items.append(.flexibleSpace())
        }
        if allowedActions.contains(.deleteUnused) || allowedActions.contains(.delete) {
            let moreButton = UIBarButtonItem(title: LString.titleMoreActions, image: .symbol(.standaloneMore))
            let deleteUnusedAction = UIAction(
                title: LString.actionDeleteUnusedIcons,
                image: .symbol(.trash),
                attributes: customIcons.isEmpty ? [.destructive, .disabled] : [.destructive],
                handler: { [weak self, weak moreButton] _ in
                    guard let self, let moreButton else { return }
                    delegate?.didPressDeleteUnusedIcons(in: self, at: moreButton.asPopoverAnchor)
                }
            )
            let deleteAllAction = UIAction(
                title: LString.actionDeleteAllCustomIcons,
                image: .symbol(.trash),
                attributes: customIcons.isEmpty ? [.destructive, .disabled] : [.destructive],
                handler: { [weak self, weak moreButton] _ in
                    guard let self, let moreButton else { return }
                    delegate?.didPressDeleteAllIcons(in: self, at: moreButton.asPopoverAnchor)
                }
            )
            let selectAction = UIAction(
                title: LString.actionSelect,
                image: .symbol(.checkmarkCircle),
                attributes: customIcons.isEmpty ? [.disabled] : [],
                handler: { [weak self] _ in
                    self?.setEditing(true, animated: true)
                }
            )
            moreButton.menu = UIMenu.make(children: [
                allowedActions.contains(.deleteUnused) ? deleteUnusedAction : nil,
                allowedActions.contains(.delete) ? deleteAllAction : nil,
                allowedActions.contains(.delete) ? selectAction : nil,
            ])

            if items.isEmpty {
                items.append(.flexibleSpace()) // ensure left padding before "More"
            } else {
                items.remove(at: 0) // remove left padding before "Download"
            }
            items.append(moreButton)
        }

        setToolbarItems(items.isEmpty ? nil : items, animated: true)
        setupImportIconButton()
    }

    private func updateToolbar() {
        guard isMultiSelecting else {
            setupToolbar()
            return
        }

        let deleteButton = UIBarButtonItem(
            title: LString.actionDelete,
            style: .plain,
            target: self,
            action: #selector(didPressDeleteSelectedIcons))
        deleteButton.tintColor = .destructiveTint
        deleteButton.isEnabled = getSelectedCustomIcons().count > 0

        let cancelButton = UIBarButtonItem(
            title: LString.actionCancel,
            style: .plain,
            target: self,
            action: #selector(didPressCancelSelection))

        setToolbarItems([deleteButton, .flexibleSpace(), cancelButton], animated: true)
    }
}

extension ItemIconPicker {
    func selectIcon(for item: DatabaseItem?) {
        guard let item else {
            selectedItem = nil
            refresh()
            return
        }

        if let iconID = (item as? Group)?.iconID ?? (item as? Entry)?.iconID {
            selectedItem = .standard(iconID)
        }

        let customIconUUID = (item as? Group2)?.customIconUUID ?? (item as? Entry2)?.customIconUUID
        if let uuid = customIconUUID,
           customIcons.contains(where: { $0.uuid == uuid })
        {
            selectedItem = .custom(uuid)
        }
        refresh()
    }

    private func deselectAll() {
        _collectionView.indexPathsForSelectedItems?.forEach {
            _collectionView.deselectItem(at: $0, animated: false)
        }
    }

    private func getSelectedCustomIcons() -> Set<UUID> {
        var result = Set<UUID>()
        for indexPath in _collectionView.indexPathsForSelectedItems ?? [] {
            if case let .custom(uuid) = _dataSource.itemIdentifier(for: indexPath) {
                result.insert(uuid)
            }
        }
        return result
    }

    private func didActivateItem(_ item: Item) {
        guard !isMultiSelecting else {
            return
        }
        switch item {
        case .standard(let iconID):
            delegate?.didSelect(standardIcon: iconID, in: self)
        case .custom(let uuid):
            delegate?.didSelect(customIcon: uuid, in: self)
        }
    }

    @objc private func didPressDownloadIcon(_ sender: UIBarButtonItem) {
        delegate?.didPressDownloadIcon(in: self, at: sender.asPopoverAnchor)
    }

    @objc private func didPressDeleteSelectedIcons(_ sender: UIBarButtonItem) {
        let selectedCustomIcons = getSelectedCustomIcons()
        guard selectedCustomIcons.count > 0 else {
            return
        }
        delegate?.didPressDeleteIcons(icons: selectedCustomIcons, in: self, at: sender.asPopoverAnchor)
    }

    @objc private func didPressCancelSelection(_ sender: UIBarButtonItem) {
        setEditing(false, animated: true)
    }
}
