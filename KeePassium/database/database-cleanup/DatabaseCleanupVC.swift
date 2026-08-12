//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

private typealias Formatter = DatabaseCleanupFormatter

final class DatabaseCleanupVC: BaseListViewController<DatabaseCleanupVC.Section, DatabaseCleanupVC.Item> {
    protocol Delegate: AnyObject {
        func didPressDismiss(in viewController: DatabaseCleanupVC)
        func didChangeOptions(_ options: DatabaseCleanupOptions, in viewController: DatabaseCleanupVC)
        func didPressPreviewCategory(_ category: DatabaseCleanupService.Category, in viewController: DatabaseCleanupVC)
        func didPressReview(in viewController: DatabaseCleanupVC)
    }

    enum Section: Int, CaseIterable, ListSection {
        case size
        case recycleBin
        case entryHistory
        case expiredEntries
        case historyAttachments
        case unusedIcons
        case largeIcons
        case largeAttachments
        case pluginData
        case review

        var category: DatabaseCleanupService.Category? {
            switch self {
            case .size, .review: return nil
            case .recycleBin: return .recycleBin
            case .entryHistory: return .entryHistory
            case .expiredEntries: return .expiredEntries
            case .historyAttachments: return .historyAttachments
            case .unusedIcons: return .unusedCustomIcons
            case .largeIcons: return .largeCustomIcons
            case .largeAttachments: return .largeAttachments
            case .pluginData: return .pluginData
            }
        }

        var header: String? {
            switch self {
            case .recycleBin: return LString.databaseCleanupRecommended
            case .largeIcons: return LString.databaseCleanupAdvanced
            default: return nil
            }
        }

        var footer: String? {
            switch self {
            case .size: return LString.databaseCleanupUncompressedFootnote
            default: return nil
            }
        }
    }

    enum Item: Hashable, ListItemProtocol {
        case size
        case option(DatabaseCleanupService.Category)
        case picker(DatabaseCleanupService.Category)
        case preview(DatabaseCleanupService.Category)
        case description(String)
        case review

        var canBeHighlighted: Bool {
            switch self {
            case .picker:
                return true
            case .size, .option, .preview, .description, .review:
                return false
            }
        }

        var primaryAction: (() -> Void)? { nil }
    }

    private enum RefreshStyle {
        case allContent
        case animatedStructure
        case categoryContent(DatabaseCleanupService.Category)
    }

    weak var delegate: Delegate?
    var database: Database?
    var options = DatabaseCleanupOptions()
    var compressedByteCount = 0
    var inventory: DatabaseInventory?
    var report: DatabaseCleanupService.Report? {
        didSet {
            guard _dataSource != nil else { return }
            let refreshStyle = nextRefreshStyle
            nextRefreshStyle = .allContent
            applySnapshot(refreshStyle)
        }
    }

    private var nextRefreshStyle = RefreshStyle.allContent

    private var sizeCellRegistration:
        UICollectionView.CellRegistration<DatabaseCleanupSizeCell, Item>!
    private var descriptionCellRegistration:
        UICollectionView.CellRegistration<UICollectionViewListCell, Item>!

    private lazy var closeButton = UIBarButtonItem(
        barButtonSystemItem: .close,
        target: self,
        action: #selector(didPressDismiss)
    )

    override init() {
        super.init()
        title = LString.databaseCleanupTitle
        navigationItem.largeTitleDisplayMode = .never
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.leftBarButtonItem = closeButton
        view.backgroundColor = .systemGroupedBackground
    }

    override func _makeLayout() -> UICollectionViewLayout {
        let layoutConfiguration = UICollectionViewCompositionalLayoutConfiguration()
        layoutConfiguration.interSectionSpacing = 16
        return UICollectionViewCompositionalLayout(
            sectionProvider: { [weak self] sectionIndex, environment in
                guard let self else { return nil }
                let visible = visibleSections
                let cleanupSection = sectionIndex < visible.count ? visible[sectionIndex] : .size
                var configuration = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
                configuration.backgroundColor = .systemGroupedBackground
                let hasHeader = headerText(for: cleanupSection, in: visible) != nil
                configuration.headerMode = hasHeader ? .supplementary : .none
                configuration.footerMode = cleanupSection.footer == nil ? .none : .supplementary
                let section = NSCollectionLayoutSection.list(
                    using: configuration,
                    layoutEnvironment: environment
                )
                var contentInsets = section.contentInsets
                contentInsets.top = cleanupSection == .size ? 16 : 0
                contentInsets.bottom = 0
                section.contentInsets = contentInsets
                return section
            },
            configuration: layoutConfiguration
        )
    }

    override func _makeSectionHeaderRegistration()
        -> UICollectionView.SupplementaryRegistration<UICollectionViewListCell>
    {
        return UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { [weak self] view, _, indexPath in
            guard let self,
                  let section = _dataSource.sectionIdentifier(for: indexPath.section)
            else { return }
            var content = view.defaultContentConfiguration()
            content.text = headerText(for: section, in: visibleSections)
            view.contentConfiguration = content
        }
    }

    private var visibleSections: [Section] {
        return Section.allCases.filter { section in
            guard let category = section.category else { return true }
            guard let database else { return true }
            return category.isApplicable(to: database)
        }
    }

    private func headerText(for section: Section, in visible: [Section]) -> String? {
        switch section {
        case .recycleBin:
            return LString.databaseCleanupRecommended
        default:
            break
        }
        let advancedSections: [Section] = [.largeIcons, .largeAttachments, .pluginData]
        let firstAdvanced = advancedSections.first { visible.contains($0) }
        return section == firstAdvanced ? LString.databaseCleanupAdvanced : nil
    }

    override func _setupCollectionView() {
        super._setupCollectionView()
        _collectionView.alwaysBounceVertical = true
    }

    override func _setupDataSource() {
        sizeCellRegistration = UICollectionView.CellRegistration<DatabaseCleanupSizeCell, Item> {
            [weak self] cell, _, _ in
            guard let self, let inventory else { return }
            cell.configure(inventory: inventory, compressedByteCount: compressedByteCount)
        }
        descriptionCellRegistration = UICollectionView.CellRegistration<UICollectionViewListCell, Item> {
            cell, _, item in
            guard case .description(let text) = item else { return }
            var configuration = UIListContentConfiguration.cell()
            configuration.text = text
            configuration.textProperties.font = .preferredFont(forTextStyle: .callout)
            configuration.textProperties.color = .secondaryLabel
            cell.contentConfiguration = configuration
            cell.accessories = []
        }
        super._setupDataSource()
    }

    override func _dequeueCell(
        for item: Item,
        at indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell? {
        switch item {
        case .size:
            return collectionView.dequeueConfiguredReusableCell(
                using: sizeCellRegistration,
                for: indexPath,
                item: item
            )
        case .option(let category):
            return collectionView.dequeueConfiguredReusableCell(
                using: _toggleCellRegistration,
                for: indexPath,
                item: makeToggleConfig(for: category)
            )
        case .picker(let category):
            return collectionView.dequeueConfiguredReusableCell(
                using: _pickerCellRegistration,
                for: indexPath,
                item: makePickerConfig(for: category)
            )
        case .preview(let category):
            return collectionView.dequeueConfiguredReusableCell(
                using: _basicCellRegistration,
                for: indexPath,
                item: makePreviewConfig(for: category)
            )
        case .description:
            return collectionView.dequeueConfiguredReusableCell(
                using: descriptionCellRegistration,
                for: indexPath,
                item: item
            )
        case .review:
            return collectionView.dequeueConfiguredReusableCell(
                using: _buttonCellRegistration,
                for: indexPath,
                item: makeReviewConfig()
            )
        }
    }

    override func refresh() {
        applySnapshot(.allContent)
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        shouldHighlightItemAt indexPath: IndexPath
    ) -> Bool {
        switch _dataSource.itemIdentifier(for: indexPath) {
        case .preview(let category):
            return previewCount(for: category) > 0
        case .review:
            return (report?.selectedByteCount ?? 0) > 0
        default:
            return super.collectionView(collectionView, shouldHighlightItemAt: indexPath)
        }
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        performPrimaryActionForItemAt indexPath: IndexPath
    ) {
        switch _dataSource.itemIdentifier(for: indexPath) {
        case .preview(let category):
            guard previewCount(for: category) > 0 else { return }
            delegate?.didPressPreviewCategory(category, in: self)
        case .review:
            guard (report?.selectedByteCount ?? 0) > 0 else { return }
            delegate?.didPressReview(in: self)
        default:
            super.collectionView(collectionView, performPrimaryActionForItemAt: indexPath)
        }
    }

    private func applySnapshot(_ refreshStyle: RefreshStyle) {
        guard _dataSource != nil else { return }
        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        for section in visibleSections {
            snapshot.appendSections([section])
            snapshot.appendItems(items(in: section), toSection: section)
        }

        let requestedItems: Set<Item>
        let animatesChanges: Bool
        switch refreshStyle {
        case .allContent:
            requestedItems = Set(snapshot.itemIdentifiers)
            animatesChanges = false
        case .animatedStructure:
            requestedItems = [.review]
            animatesChanges = true
        case .categoryContent(let category):
            requestedItems = [.option(category), .picker(category), .preview(category), .review]
            animatesChanges = false

            UIAccessibility.post(
                notification: .announcement,
                argument: NSAttributedString(
                    string: savingsText(for: category),
                    attributes: [.accessibilitySpeechAnnouncementPriority: UIAccessibilityPriority.high]
                )
            )
        }

        let currentItems = Set(_dataSource.snapshot().itemIdentifiers)
        snapshot.reconfigureItems(Array(requestedItems.intersection(currentItems)))
        _dataSource.apply(snapshot, animatingDifferences: animatesChanges)
    }

    private func items(in section: Section) -> [Item] {
        switch section {
        case .size: return [.size]
        case .review: return [.review]
        default: break
        }
        guard let category = section.category else { return [] }
        var items = [Item.option(category)]
        switch category {
        case .entryHistory where options.deleteEntryHistory:
            items.append(.picker(category))
        case .unusedCustomIcons where options.deleteUnusedCustomIcons:
            items.append(.preview(category))
        case .largeCustomIcons where options.deleteLargeCustomIcons,
             .largeAttachments where options.deleteLargeAttachments,
             .expiredEntries where options.deleteExpiredEntries:
            items.append(contentsOf: [.picker(category), .preview(category)])
        default:
            break
        }
        if let descriptionText = description(for: category) {
            items.append(.description(descriptionText))
        }
        return items
    }

    private func makeToggleConfig(for category: DatabaseCleanupService.Category) -> ToggleCell.Config {
        return ToggleCell.Config(
            title: category.actionTitle,
            subtitle: savingsText(for: category),
            isOn: options.isEnabled(category),
            handler: { [weak self] config in
                self?.applyOptionsChange(.animatedStructure) {
                    self?.options.setEnabled(config.isOn, for: category)
                }
            }
        )
    }

    private func savingsText(for category: DatabaseCleanupService.Category) -> String {
        let savings = report?.standaloneEstimate(for: category).reclaimedByteCount ?? 0
        guard savings > 0 else {
            return LString.databaseCleanupNothingToDelete
        }
        return String.localizedStringWithFormat(
            LString.databaseCleanupSaveUpToTemplate,
            Formatter.size(byteCount: savings))
    }

    private func makePickerConfig(for category: DatabaseCleanupService.Category) -> PickerCell.Config {
        switch category {
        case .entryHistory:
            return PickerCell.Config(
                title: LString.databaseCleanupOlderThan,
                value: Formatter.duration(months: options.historyAgeMonths),
                menu: makeMenu(
                    for: category,
                    keyPath: \.historyAgeMonths,
                    presets: Presets.HistoryAge.self
                )
            )
        case .largeCustomIcons:
            return PickerCell.Config(
                title: LString.databaseCleanupSizeLimit,
                value: Formatter.overSizeLimit(byteCount: options.iconSizeThreshold),
                menu: makeMenu(
                    for: category,
                    keyPath: \.iconSizeThreshold,
                    presets: Presets.IconSizeThreshold.self
                )
            )
        case .largeAttachments:
            return PickerCell.Config(
                title: LString.databaseCleanupSizeLimit,
                value: Formatter.overSizeLimit(byteCount: options.attachmentSizeThreshold),
                menu: makeMenu(
                    for: category,
                    keyPath: \.attachmentSizeThreshold,
                    presets: Presets.AttachmentSizeThreshold.self
                )
            )
        case .expiredEntries:
            return PickerCell.Config(
                title: LString.databaseCleanupExpiredMoreThan,
                value: Formatter.duration(months: options.expiredAgeMonths),
                menu: makeMenu(
                    for: category,
                    keyPath: \.expiredAgeMonths,
                    presets: Presets.ExpiredAge.self
                )
            )
        default:
            fatalError("Unexpected database cleanup picker")
        }
    }

    private func makePreviewConfig(for category: DatabaseCleanupService.Category) -> BasicCell.Config {
        let count = previewCount(for: category)
        guard count > 0 else {
            return BasicCell.Config(
                title: LString.databaseCleanupItemsToBeDeleted,
                subtitle: LString.databaseCleanupItemsToBeDeletedNone,
                decorators: [.value],
                handler: nil
            )
        }

        let itemCountString = String.localizedStringWithFormat(LString.itemsCountTemplate, count)
        return BasicCell.Config(
            title: LString.databaseCleanupItemsToBeDeleted,
            subtitle: itemCountString,
            decorators: [.value],
            fixedAccessories: [.disclosureIndicator()],
            handler: { [weak self] in
                guard let self else { return }
                delegate?.didPressPreviewCategory(category, in: self)
            }
        )
    }

    private func makeReviewConfig() -> PillButtonCell.Config {
        return PillButtonCell.Config(
            title: LString.databaseCleanupReviewChanges,
            isEnabled: (report?.selectedByteCount ?? 0) > 0,
            handler: { [weak self] in
                guard let self else { return }
                delegate?.didPressReview(in: self)
            }
        )
    }

    private func description(for category: DatabaseCleanupService.Category) -> String? {
        switch category {
        case .entryHistory: return LString.databaseCleanupEntryHistoryDescription
        case .historyAttachments: return LString.databaseCleanupHistoryAttachmentsDescription
        case .largeCustomIcons: return LString.databaseCleanupLargeIconsDescription
        case .largeAttachments: return LString.databaseCleanupDeleteLargeAttachmentsDescription
        case .pluginData: return LString.databaseCleanupPluginDataDescription
        case .recycleBin,
             .unusedCustomIcons,
             .expiredEntries:
            return nil
        }
    }

    @objc private func didPressDismiss() {
        delegate?.didPressDismiss(in: self)
    }
}

extension DatabaseCleanupVC {
    private func previewCount(for category: DatabaseCleanupService.Category) -> Int {
        guard let report else { return 0 }
        switch category {
        case .unusedCustomIcons: return report.unusedIcons.count
        case .largeCustomIcons: return report.largeIcons.count
        case .largeAttachments: return report.largeAttachments.count
        case .expiredEntries: return report.expiredEntries.count
        default: return 0
        }
    }

    private func applyOptionsChange(_ refreshStyle: RefreshStyle, _ change: () -> Void) {
        change()
        nextRefreshStyle = refreshStyle
        delegate?.didChangeOptions(options, in: self)
    }

    private func makeMenu<T: DatabaseCleanupPreset>(
        for category: DatabaseCleanupService.Category,
        keyPath: WritableKeyPath<DatabaseCleanupOptions, Int>,
        presets: T.Type
    ) -> UIMenu {
        let selectedValue = options[keyPath: keyPath]
        let categories = T.allCases.map { preset in
            UIAction(
                title: preset.title,
                state: preset.rawValue == selectedValue ? .on : .off
            ) { [weak self] _ in
                guard let self else { return }
                applyOptionsChange(.categoryContent(category)) {
                    self.options[keyPath: keyPath] = preset.rawValue
                }
            }
        }
        return UIMenu(inlineChildren: categories)
    }
}
