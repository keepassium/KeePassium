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

final class DatabaseCleanupItemsVC:
    BaseListViewController<DatabaseCleanupItemsVC.Section, DatabaseCleanupItemsVC.Item>
{
    enum Content {
        case icons([DatabaseCleanupService.IconItem])
        case attachments([DatabaseCleanupService.AttachmentItem])
        case entries([DatabaseCleanupService.ExpiredEntryItem])

        var items: [Item] {
            switch self {
            case .icons(let items):
                return items.indices.map(Item.icon)
            case .attachments(let items):
                return items.indices.map(Item.attachment)
            case .entries(let items):
                return items.indices.map(Item.entry)
            }
        }

        var sorted: Content {
            switch self {
            case .icons(let items):
                return .icons(items.sorted { $0.byteCount > $1.byteCount })
            case .attachments(let items):
                return .attachments(items.sorted { $0.byteCount > $1.byteCount })
            case .entries(let items):
                return .entries(items.sorted { $0.expiryTime < $1.expiryTime })
            }
        }
    }

    enum Section: Hashable, CaseIterable, ListSection {
        case main
        var header: String? { nil }
        var footer: String? { nil }
    }

    enum Item: Hashable, ListItemProtocol {
        case icon(Int)
        case attachment(Int)
        case entry(Int)

        var canBeHighlighted: Bool { false }
        var primaryAction: (() -> Void)? { nil }
    }

    private let content: Content
    private let subtitle: String?

    private var iconCellRegistration:
        UICollectionView.CellRegistration<DatabaseCleanupIconCell, Item>!
    private var entryCellRegistration:
        UICollectionView.CellRegistration<EntryListCell, Item>!

    init(title: String, subtitle: String?, content: Content) {
        self.content = content.sorted
        self.subtitle = subtitle
        super.init()
        self.title = title
        navigationItem.largeTitleDisplayMode = .never
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        switch content {
        case .icons:
            view.backgroundColor = .systemBackground
        case .attachments, .entries:
            view.backgroundColor = .systemGroupedBackground
        }
    }

    override func _makeLayout() -> UICollectionViewLayout {
        switch content {
        case .icons:
            return makeIconLayout()
        case .attachments, .entries:
            return makeListLayout()
        }
    }

    private func makeIconLayout() -> UICollectionViewLayout {
        let showsHeader = subtitle != nil
        return UICollectionViewCompositionalLayout { _, environment in
            let sectionInset = CGFloat(16)
            let spacing = CGFloat(12)
            let availableWidth = environment.container.effectiveContentSize.width - 2 * sectionInset
            let columnCount = max(4, Int((availableWidth + spacing) / 84))
            let itemWidth = (availableWidth - CGFloat(columnCount - 1) * spacing) / CGFloat(columnCount)
            let itemSize = NSCollectionLayoutSize(
                widthDimension: .absolute(itemWidth),
                heightDimension: .estimated(88)
            )
            let item = NSCollectionLayoutItem(layoutSize: itemSize)
            let groupSize = NSCollectionLayoutSize(
                widthDimension: .fractionalWidth(1),
                heightDimension: .estimated(88)
            )
            let group = NSCollectionLayoutGroup.horizontal(
                layoutSize: groupSize,
                repeatingSubitem: item,
                count: columnCount
            )
            group.interItemSpacing = .fixed(spacing)
            let section = NSCollectionLayoutSection(group: group)
            section.interGroupSpacing = spacing
            section.contentInsets = NSDirectionalEdgeInsets(
                top: 12,
                leading: sectionInset,
                bottom: 20,
                trailing: sectionInset
            )
            if showsHeader {
                let headerSize = NSCollectionLayoutSize(
                    widthDimension: .fractionalWidth(1),
                    heightDimension: .estimated(36)
                )
                section.boundarySupplementaryItems = [
                    NSCollectionLayoutBoundarySupplementaryItem(
                        layoutSize: headerSize,
                        elementKind: UICollectionView.elementKindSectionHeader,
                        alignment: .top
                    ),
                ]
            }
            return section
        }
    }

    private func makeListLayout() -> UICollectionViewLayout {
        var configuration = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
        configuration.backgroundColor = .systemGroupedBackground
        configuration.headerMode = subtitle == nil ? .none : .supplementary
        var separatorConfiguration = configuration.separatorConfiguration
        separatorConfiguration.bottomSeparatorInsets = NSDirectionalEdgeInsets(
            top: 0,
            leading: 16,
            bottom: 0,
            trailing: 0
        )
        configuration.separatorConfiguration = separatorConfiguration
        return UICollectionViewCompositionalLayout.list(using: configuration)
    }

    override func _setupCollectionView() {
        super._setupCollectionView()
        _collectionView.backgroundColor = .clear
        _collectionView.alwaysBounceVertical = true
    }

    override func _setupDataSource() {
        iconCellRegistration = UICollectionView.CellRegistration<DatabaseCleanupIconCell, Item> {
            [weak self] cell, _, item in
            guard let self,
                  case .icon(let index) = item,
                  case .icons(let icons) = content
            else { return }
            cell.configure(with: icons[index])
        }
        entryCellRegistration = UICollectionView.CellRegistration<EntryListCell, Item> {
            [weak self] cell, _, item in
            guard let self,
                  case .entry(let index) = item,
                  case .entries(let entries) = content
            else { return }
            let entry = entries[index]
            cell.configure(
                with: entry.entry,
                subtitle: Formatter.expiredDate(entry.expiryTime)
            )
        }
        super._setupDataSource()

        let isGridHeader: Bool
        if case .icons = content {
            isGridHeader = true
        } else {
            isGridHeader = false
        }
        let subtitle = self.subtitle
        let headerRegistration = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { view, _, _ in
            var configuration = view.defaultContentConfiguration()
            configuration.text = subtitle
            if isGridHeader {
                configuration.textProperties.font = .preferredFont(forTextStyle: .subheadline)
                configuration.textProperties.color = .secondaryLabel
                configuration.textProperties.numberOfLines = 0
            }
            configuration.textProperties.transform = .none
            view.contentConfiguration = configuration
        }
        _dataSource.supplementaryViewProvider = { collectionView, kind, indexPath in
            guard kind == UICollectionView.elementKindSectionHeader else { return nil }
            return collectionView.dequeueConfiguredReusableSupplementary(
                using: headerRegistration,
                for: indexPath
            )
        }
    }

    override func _dequeueCell(
        for item: Item,
        at indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell? {
        switch item {
        case .icon:
            return collectionView.dequeueConfiguredReusableCell(
                using: iconCellRegistration,
                for: indexPath,
                item: item
            )
        case .attachment(let index):
            guard case .attachments(let attachments) = content else { return nil }
            return collectionView.dequeueConfiguredReusableCell(
                using: _basicCellRegistration,
                for: indexPath,
                item: makeAttachmentConfig(attachments[index])
            )
        case .entry:
            return collectionView.dequeueConfiguredReusableCell(
                using: entryCellRegistration,
                for: indexPath,
                item: item
            )
        }
    }

    private func makeAttachmentConfig(
        _ item: DatabaseCleanupService.AttachmentItem
    ) -> BasicCell.Config {
        return BasicCell.Config(
            title: item.name,
            subtitle: Formatter.size(byteCount: item.byteCount),
            decorators: [.value],
            handler: nil
        )
    }

    override func refresh() {
        applySnapshot()
    }

    private func applySnapshot() {
        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        snapshot.appendSections([.main])
        snapshot.appendItems(content.items)
        _dataSource.apply(snapshot, animatingDifferences: false)
    }
}

private final class DatabaseCleanupIconCell: UICollectionViewCell {
    private let imageContainer: UIView = {
        let view = UIView()
        view.backgroundColor = .tertiarySystemFill
        view.layer.cornerRadius = 14
        return view
    }()

    private let imageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()

    private let captionLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .caption2)
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        label.adjustsFontForContentSizeCategory = true
        return label
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)

        imageContainer.addSubview(imageView)
        imageView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            imageView.centerXAnchor.constraint(equalTo: imageContainer.centerXAnchor),
            imageView.centerYAnchor.constraint(equalTo: imageContainer.centerYAnchor),
            imageView.widthAnchor.constraint(equalToConstant: UIImage.kpIconMaxSize),
            imageView.heightAnchor.constraint(equalToConstant: UIImage.kpIconMaxSize),
        ])

        let stack = UIStackView(arrangedSubviews: [imageContainer, captionLabel])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 6
        contentView.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor),
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            imageContainer.widthAnchor.constraint(equalToConstant: 56),
            imageContainer.heightAnchor.constraint(equalToConstant: 56),
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    func configure(with item: DatabaseCleanupService.IconItem) {
        imageView.image = UIImage(data: item.icon.data.asData)
        captionLabel.text = Formatter.size(byteCount: item.byteCount)
    }
}
