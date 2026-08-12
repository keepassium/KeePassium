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

final class DatabaseCleanupReviewVC:
    BaseListViewController<DatabaseCleanupReviewVC.Section, DatabaseCleanupReviewVC.Item>
{
    protocol Delegate: AnyObject {
        func didToggleBackup(shouldBackup: Bool, in viewController: DatabaseCleanupReviewVC)
        func didPressConfirm(in viewController: DatabaseCleanupReviewVC)
    }

    enum Section: Hashable, CaseIterable, ListSection {
        case results
        case backup
        case confirm

        var header: String? { nil }
        var footer: String? {
            switch self {
            case .results:
                return LString.databaseCleanupOverlappingFootnote
            default:
                return nil
            }
        }
    }

    enum Item: Hashable, ListItemProtocol {
        case result(Int)
        case summary
        case backupToggle
        case confirm

        var canBeHighlighted: Bool { false }
        var primaryAction: (() -> Void)? { nil }
    }

    weak var delegate: Delegate?

    private let report: DatabaseCleanupService.Report
    private var options: DatabaseCleanupOptions
    private let visibleEstimates: [DatabaseCleanupService.Estimate]

    private var isConfirmButtonEnabled = false

    private var listCellRegistration:
        UICollectionView.CellRegistration<UICollectionViewListCell, Item>!

    init(report: DatabaseCleanupService.Report, options: DatabaseCleanupOptions) {
        self.report = report
        self.options = options
        visibleEstimates = report.selectedEstimates.filter { $0.itemCount > 0 || $0.reclaimedByteCount > 0 }
        super.init()
        title = LString.databaseCleanupReviewTitle
        navigationItem.largeTitleDisplayMode = .never
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    func setShouldBackupBeforeCleanup(_ shouldBackup: Bool) {
        options.shouldBackupBeforeCleanup = shouldBackup
        var snapshot = _dataSource.snapshot()
        snapshot.reconfigureItems([.backupToggle])
        _dataSource.apply(snapshot, animatingDifferences: false)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGroupedBackground
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !isConfirmButtonEnabled else { return }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.isConfirmButtonEnabled = true
            self?.refresh()
        }
    }

    override func _makeLayout() -> UICollectionViewLayout {
        return UICollectionViewCompositionalLayout { sectionIndex, environment in
            let section = Section.allCases[sectionIndex]
            var configuration = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
            configuration.backgroundColor = .systemGroupedBackground
            configuration.footerMode = section.footer != nil ? .supplementary : .none
            let layoutSection = NSCollectionLayoutSection.list(
                using: configuration,
                layoutEnvironment: environment
            )
            switch section {
            case .results, .confirm:
                layoutSection.contentInsets.top = 16
            case .backup:
                break
            }
            return layoutSection
        }
    }

    override func _setupCollectionView() {
        super._setupCollectionView()
        _collectionView.alwaysBounceVertical = true
    }

    override func _setupDataSource() {
        listCellRegistration = UICollectionView.CellRegistration<UICollectionViewListCell, Item> {
            [weak self] cell, _, item in
            guard let self else { return }
            switch item {
            case .summary:
                configureCell(
                    cell,
                    title: LString.databaseCleanupTotalSavings,
                    subtitle: nil,
                    valueText: Formatter.sizeKB(byteCount: report.selectedByteCount),
                    isSummary: true
                )
            case .result(let index):
                let estimate = visibleEstimates[index]
                configureCell(
                    cell,
                    title: estimate.category.title,
                    subtitle: subtitle(for: estimate),
                    valueText: Formatter.sizeKB(byteCount: estimate.reclaimedByteCount)
                )
            case .backupToggle, .confirm:
                break
            }
        }
        super._setupDataSource()
    }

    override func _dequeueCell(
        for item: Item,
        at indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell? {
        switch item {
        case .summary, .result:
            return collectionView.dequeueConfiguredReusableCell(
                using: listCellRegistration,
                for: indexPath,
                item: item
            )
        case .backupToggle:
            return collectionView.dequeueConfiguredReusableCell(
                using: _toggleCellRegistration,
                for: indexPath,
                item: makeBackupToggleConfig()
            )
        case .confirm:
            return collectionView.dequeueConfiguredReusableCell(
                using: _buttonCellRegistration,
                for: indexPath,
                item: makeConfirmButtonConfig()
            )
        }
    }

    override func refresh() {
        applySnapshot()
    }

    private func applySnapshot() {
        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        snapshot.appendSections(Section.allCases)
        snapshot.appendItems(
            visibleEstimates.indices.map { .result($0) },
            toSection: .results
        )
        snapshot.appendItems([.summary], toSection: .results)
        snapshot.appendItems([.backupToggle], toSection: .backup)
        snapshot.appendItems([.confirm], toSection: .confirm)
        let currentItems = Set(_dataSource.snapshot().itemIdentifiers)
        snapshot.reconfigureItems(Array(currentItems.intersection(snapshot.itemIdentifiers)))
        _dataSource.apply(snapshot, animatingDifferences: false)
    }

    private func makeConfirmButtonConfig() -> PillButtonCell.Config {
        return PillButtonCell.Config(
            title: LString.databaseCleanupConfirm,
            role: .destructive,
            isEnabled: isConfirmButtonEnabled,
            handler: { [weak self] in
                guard let self else { return }
                delegate?.didPressConfirm(in: self)
            }
        )
    }

    private func makeBackupToggleConfig() -> ToggleCell.Config {
        return ToggleCell.Config(
            title: LString.databaseCleanupBackupToggle,
            isOn: options.shouldBackupBeforeCleanup,
            handler: { [weak self] config in
                guard let self else { return }
                delegate?.didToggleBackup(shouldBackup: config.isOn, in: self)
            }
        )
    }

    private func configureCell(
        _ cell: UICollectionViewListCell,
        title: String,
        subtitle: String?,
        valueText: String,
        isSummary: Bool = false
    ) {
        var configuration = UIListContentConfiguration.subtitleCell()
        configuration.text = title
        configuration.textProperties.font = .preferredFont(forTextStyle: .body)
        configuration.textProperties.numberOfLines = 0
        configuration.textProperties.alignment = isSummary ? .center : .natural
        configuration.secondaryText = subtitle
        configuration.secondaryTextProperties.color = .secondaryLabel
        configuration.secondaryTextProperties.font = .preferredFont(forTextStyle: .footnote)
        configuration.secondaryTextProperties.numberOfLines = 0
        configuration.textToSecondaryTextVerticalPadding = 2
        configuration.directionalLayoutMargins = NSDirectionalEdgeInsets(
            top: 12,
            leading: 0,
            bottom: 12,
            trailing: 0
        )
        cell.contentConfiguration = configuration

        let valueLabel = UILabel()
        valueLabel.font = .preferredFont(forTextStyle: .body)
        valueLabel.adjustsFontForContentSizeCategory = true
        valueLabel.text = valueText
        valueLabel.sizeToFit()
        cell.accessories = [
            .customView(configuration: .init(customView: valueLabel, placement: .trailing()))
        ]
    }

    private func subtitle(for estimate: DatabaseCleanupService.Estimate) -> String? {
        switch estimate.category {
        case .recycleBin, .unusedCustomIcons:
            return String.localizedStringWithFormat(LString.itemsCountTemplate, estimate.itemCount)
        case .entryHistory:
            return Formatter.entriesOlderThan(months: options.historyAgeMonths)
        case .historyAttachments:
            return nil
        case .largeCustomIcons:
            return nil
        case .largeAttachments:
            return LString.databaseCleanupDeleteLargeAttachmentsDescription
        case .expiredEntries:
            return Formatter.expiredMoreThan(months: options.expiredAgeMonths)
        case .pluginData:
            return nil
        }
    }
}
