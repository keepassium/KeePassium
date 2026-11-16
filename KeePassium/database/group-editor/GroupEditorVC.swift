//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import KeePassiumLib
import UIKit

protocol GroupEditorDelegate: AnyObject {
    func didPressCancel(in groupEditor: GroupEditorVC)
    func didPressDone(in groupEditor: GroupEditorVC)
    func didPressChangeIcon(at popoverAnchor: PopoverAnchor?, in groupEditor: GroupEditorVC)
    func didPressRandomizer(for textInput: TextInputView, in groupEditor: GroupEditorVC)
    func didPressTags(in groupEditor: GroupEditorVC)
}

final class GroupEditorVC: BaseListViewController<GroupEditorVC.Section, GroupEditorVC.Item> {
    enum ExtraField {
        case tags
        case notes
    }

    enum Section: ListSection {
        case title
        case notes
        case tags
        case properties

        var header: String? { nil }
        var footer: String? { nil }

        var topInset: CGFloat {
            switch self {
            case .title:
                return 16
            case .notes, .tags, .properties:
                return 0
            }
        }
    }

    enum Item: Hashable {
        case title
        case tags(BasicTagsCell.Config)
        case notes(TextViewCollectionCell.Config)
        case property(PickerCell.Config)
    }

    private enum InputID {
        static let notes = "notes"
    }

    private lazy var closeButton = UIBarButtonItem(
        barButtonSystemItem: .cancel,
        target: self,
        action: #selector(didPressCancel))

    private lazy var doneButton = UIBarButtonItem(
        systemItem: .done,
        primaryAction: UIAction { [weak self] _ in
            self?.didPressDone()
        },
        menu: nil)

    weak var delegate: GroupEditorDelegate?

    private let group: Group
    private let parentGroup: Group?
    private let extraFields: Set<ExtraField>
    private var isFirstFocus = true
    private var properties: [Property]
    private let isSmartGroup: Bool

    private var titleCellRegistration: UICollectionView
        .CellRegistration<GroupEditorTitleCell, Void>!
    private var tagsCellRegistration: UICollectionView
        .CellRegistration<BasicTagsCell, BasicTagsCell.Config>!
    private var notesCellRegistration: UICollectionView
        .CellRegistration<GroupEditorNotesCell, TextViewCollectionCell.Config>!

    init(
        group: Group,
        parent: Group?,
        extraFields: any Collection<ExtraField>,
        properties: [Property],
        isSmartGroup: Bool
    ) {
        self.group = group
        self.parentGroup = parent
        self.extraFields = Set(extraFields)
        self.properties = properties
        self.isSmartGroup = isSmartGroup
        super.init()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.leftBarButtonItem = closeButton
        navigationItem.rightBarButtonItem = doneButton
    }

    override func _setupCollectionView() {
        super._setupCollectionView()
        _collectionView.contentInset.bottom = 16
    }

    override func _makeLayout() -> UICollectionViewLayout {
        let configuration = UICollectionViewCompositionalLayoutConfiguration()
        configuration.interSectionSpacing = 16
        return UICollectionViewCompositionalLayout(
            sectionProvider: { [weak self] sectionIndex, environment in
                let sectionID = self?._dataSource.sectionIdentifier(for: sectionIndex)
                let list = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
                let section = NSCollectionLayoutSection.list(using: list, layoutEnvironment: environment)
                section.contentInsets.top = sectionID?.topInset ?? 0
                section.contentInsets.bottom = sectionID?.bottomInset ?? 0
                return section
            },
            configuration: configuration
        )
    }

    override func _setupDataSource() {
        titleCellRegistration = UICollectionView.CellRegistration<GroupEditorTitleCell, Void> {
            [weak self] cell, _, _ in
            self?.configure(cell: cell)
        }
        tagsCellRegistration = BasicTagsCell.makeRegistration()
        notesCellRegistration = UICollectionView.CellRegistration<GroupEditorNotesCell, TextViewCollectionCell.Config> {
            [weak self] cell, _, itemConfig in
            cell.configure(with: itemConfig)
            cell.isSmartGroup = self?.isSmartGroup ?? false
            cell.delegate = self
        }
        super._setupDataSource()
    }

    override func _dequeueCell(
        for item: Item,
        at indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell? {
        switch item {
        case .title:
            return collectionView.dequeueConfiguredReusableCell(
                using: titleCellRegistration,
                for: indexPath,
                item: ()
            )
        case .tags(let itemConfig):
            return collectionView.dequeueConfiguredReusableCell(
                using: tagsCellRegistration,
                for: indexPath,
                item: itemConfig
            )
        case .notes(let itemConfig):
            return collectionView.dequeueConfiguredReusableCell(
                using: notesCellRegistration,
                for: indexPath,
                item: itemConfig
            )
        case .property(let itemConfig):
            return collectionView.dequeueConfiguredReusableCell(
                using: _pickerCellRegistration,
                for: indexPath,
                item: itemConfig
            )
        }
    }

    override func refresh() {
        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        snapshot.appendSections([.title])
        snapshot.appendItems([.title])
        if extraFields.contains(.notes) {
            snapshot.appendSections([.notes])
            snapshot.appendItems([makeNotesItem()])
        }
        if extraFields.contains(.tags) {
            snapshot.appendSections([.tags])
            snapshot.appendItems([makeTagsItem()])
        }
        if properties.count > 0 {
            snapshot.appendSections([.properties])
            snapshot.appendItems(properties.map { makePropertyItem(for: $0) })
        }
        snapshot.reconfigureItems([.title])
        _dataSource.apply(snapshot, animatingDifferences: false)
    }

    private func makeTagsItem() -> Item {
        return .tags(BasicTagsCell.Config(
            title: LString.fieldTags,
            tags: group.tags,
            handler: { [weak self] in
                guard let self else { return }
                delegate?.didPressTags(in: self)
            }
        ))
    }

    private func makeNotesItem() -> Item {
        let title = isSmartGroup ? LString.titleSmartGroupQuery : LString.titleGroupNotes
        return .notes(TextViewCollectionCell.Config(
            title: title,
            text: group.notes,
            inputID: InputID.notes,
            smartQuotesType: isSmartGroup ? .no : .default,
            textDidChange: { [weak self] text in
                self?.group.notes = text
            }
        ))
    }

    private func makePropertyItem(for model: Property) -> Item {
        let menuActions = Property.possibleValues.map { altValue in
            UIAction(
                title: model.description(for: altValue, inheritedValue: model.inheritedValue),
                state: model.value == altValue ? .on : .off,
                handler: { [weak self] _ in
                    self?.view.endEditing(true)
                    self?.update(property: model, newValue: altValue)
                }
            )
        }
        return .property(PickerCell.Config(
            title: model.title,
            value: model.description,
            menu: UIMenu(children: menuActions)
        ))
    }

    private func configure(cell: GroupEditorTitleCell) {
        cell.delegate = self
        cell.name = group.name
        cell.icon = .kpIcon(forGroup: group)

        guard isFirstFocus else {
            return
        }

        isFirstFocus = false
        DispatchQueue.main.async {
            cell.focus()
        }
    }

    private func update(property: Property, newValue: Bool?) {
        guard let index = properties.firstIndex(where: { $0.kind == property.kind }) else {
            assertionFailure("Tried to modify a non-existent property")
            return
        }
        properties[index].value = newValue
        properties[index].apply(to: group)
        refresh()
    }

    @objc
    private func didPressCancel(_ sender: UIBarButtonItem) {
        delegate?.didPressCancel(in: self)
    }

    private func didPressDone() {
        delegate?.didPressDone(in: self)
    }
}

extension GroupEditorVC: GroupEditorTitleCellDelegate {
    func didPressReturn(in cell: GroupEditorTitleCell) {
        delegate?.didPressDone(in: self)
    }

    func didPressChangeIcon(at popoverAnchor: PopoverAnchor?, in cell: GroupEditorTitleCell) {
        delegate?.didPressChangeIcon(at: popoverAnchor, in: self)
    }

    func didPressRandomizer(for textInput: TextInputView, in cell: GroupEditorTitleCell) {
        delegate?.didPressRandomizer(for: textInput, in: self)
    }

    func isValid(groupName: String, in cell: GroupEditorTitleCell) -> Bool {
        let isReserved = group.isNameReserved(name: groupName)
        let isValid = groupName.isNotEmpty && !isReserved
        return isValid
    }

    func didChangeName(name: String, in cell: GroupEditorTitleCell) {
        group.name = name
    }

    func didChangeValidity(isValid: Bool, in cell: GroupEditorTitleCell) {
        navigationItem.rightBarButtonItem?.isEnabled = isValid
    }
}

extension GroupEditorVC: GroupEditorNotesCellDelegate {
    func didPressAboutSmartGroups(in cell: GroupEditorNotesCell) {
        URLOpener(self).open(url: URL.AppHelp.smartGroups)
    }
}
