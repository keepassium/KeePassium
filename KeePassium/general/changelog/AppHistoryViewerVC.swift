//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import KeePassiumLib
import UIKit

final class AppHistoryViewerVC: BaseListViewController<AppHistoryViewerVC.Section, AppHistoryViewerVC.Item> {

    enum Section: ListSection {
        case fallbackSeparator(date: Date)
        case historySection(index: Int, version: String, releaseDate: Date)

        var header: String? {
            switch self {
            case .fallbackSeparator:
                return nil
            case let .historySection(_, version, releaseDate):
                let formattedDate = AppHistoryViewerVC.dateFormatter.string(from: releaseDate)
                return "Version \(version) (\(formattedDate))"
            }
        }

        var footer: String? { nil }
    }

    enum Item: Hashable {
        case premiumStatus(fallbackDate: Date)
        case historyItem(section: Int, index: Int)
    }

    var appHistory: AppHistory? {
        didSet {
            refresh()
        }
    }

    private let premiumStatus: PremiumManager.Status
    private let fallbackDate: Date?

    private static let dateFormatter: DateFormatter = {
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .long
        dateFormatter.timeStyle = .none
        dateFormatter.doesRelativeDateFormatting = true
        return dateFormatter
    }()

    init(premiumStatus: PremiumManager.Status, fallbackDate: Date?) {
        self.premiumStatus = premiumStatus
        self.fallbackDate = fallbackDate
        super.init()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = LString.titleAppHistory
    }

    override func refresh() {
        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        defer {
            _dataSource.apply(snapshot, animatingDifferences: false)
        }
        guard let appHistory else { return }

        if let fallbackDate {
            snapshot.appendSections([.fallbackSeparator(date: fallbackDate)])
            snapshot.appendItems([.premiumStatus(fallbackDate: fallbackDate)])
        }
        for (sectionIndex, section) in appHistory.sections.enumerated() {
            snapshot.appendSections([
                .historySection(index: sectionIndex, version: section.version, releaseDate: section.releaseDate)
            ])
            let items = section.items.indices.map {
                Item.historyItem(section: sectionIndex, index: $0)
            }
            snapshot.appendItems(items)
        }
    }

    override func _dequeueCell(
        for item: Item,
        at indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell? {
        let config: BasicCell.Config
        var accessibilityLabel: String?
        switch item {
        case .premiumStatus(let fallbackDate):
            config = makePremiumStatusConfig(fallbackDate: fallbackDate)
            accessibilityLabel = nil
        case let .historyItem(sectionIndex, itemIndex):
            guard let section = appHistory?.sections[sectionIndex] else {
                assertionFailure("History item without app history")
                return nil
            }
            let historyItem = section.items[itemIndex]
            let isOwned = fallbackDate.map { section.releaseDate < $0 } ?? false
            config = makeHistoryItemConfig(historyItem, isOwned: isOwned)
            accessibilityLabel = "\(historyItem.change.description): \(historyItem.title)"
            if let thanksText = historyItem.thanksString {
                accessibilityLabel = "\(accessibilityLabel ?? ""). \(thanksText)"
            }
        }
        let cell = collectionView.dequeueConfiguredReusableCell(
            using: _basicCellRegistration,
            for: indexPath,
            item: config
        )
        cell.accessibilityLabel = accessibilityLabel
        return cell
    }

    private func makePremiumStatusConfig(fallbackDate: Date) -> BasicCell.Config {
        var descriptionLines = [String]()
        if fallbackDate == .distantFuture {
            descriptionLines.append(LString.perpetualLicense)
        } else {
            if premiumStatus == .subscribed {
                descriptionLines.append(LString.premiumVersion)
            }
            if let fallbackVersion = appHistory?.versionOnDate(fallbackDate) {
                descriptionLines.append(String.localizedStringWithFormat(
                    LString.premiumStatusPerpetualLicenseVersionTemplate,
                    fallbackVersion
                ))
            }
        }

        let config = BasicCell.Config(
            title: descriptionLines.joined(separator: "\n"),
            image: .symbol(.checkmarkSeal),
            handler: nil
        )
        if fallbackDate != .distantFuture {
            config.fixedAccessories = [.disclosureIndicator()]
            config.handler = { [weak self] in
                self?.scrollToDate(fallbackDate)
            }
        }
        return config
    }

    private func makeHistoryItemConfig(_ item: AppHistory.Item, isOwned: Bool) -> BasicCell.Config {
        var subtitle: String?
        if let thanksText = item.thanksString {
            subtitle = [item.github, thanksText]
                .compactMap { $0 }
                .joined(separator: " • ")
        }

        let config = BasicCell.Config(
            title: item.title,
            subtitle: subtitle,
            image: .symbol(item.change.symbolName, tint: item.change.tintColor),
            handler: nil
        )

        let itemType = LicenseManager.shared.hasAcceptableBusinessLicense ? .none : item.type
        switch itemType {
        case .none:
            break
        case .free:
            if isOwned {
                config.fixedAccessories = isOwned ? [makeLicensedAccessory(isPremium: false)] : []
            }
        case .premium:
            if isOwned {
                config.fixedAccessories = [makeLicensedAccessory(isPremium: true)]
            } else {
                config.needsPremium = true
            }
        }
        return config
    }

    private func makeLicensedAccessory(isPremium: Bool) -> UICellAccessory {
        let image: UIImage?
        let accessibilityLabel: String?
        if isPremium {
            image = .symbol(.checkmarkSealFill, tint: .systemYellow)
            accessibilityLabel = [LString.premiumFeatureGenericTitle, LString.A11y.includedInLicense]
                .joined(separator: ", ")
        } else {
            image = .symbol(.checkmarkSeal, tint: .secondaryLabel)
            accessibilityLabel = nil
        }

        let imageView = UIImageView(image: image)
        imageView.preferredSymbolConfiguration = .init(textStyle: .body)
        imageView.isAccessibilityElement = accessibilityLabel != nil
        imageView.accessibilityLabel = accessibilityLabel
        imageView.accessibilityTraits = [.staticText]
        return .customView(configuration: .init(customView: imageView, placement: .trailing()))
    }

    private func scrollToDate(_ date: Date) {
        let sections = _dataSource.snapshot().sectionIdentifiers
        let sectionIndex = sections.firstIndex(where: {
            switch $0 {
            case .fallbackSeparator:
                return false
            case let .historySection(_, _, releaseDate):
                return releaseDate < date
            }
        })
        guard let sectionIndex else {
            return
        }
        _collectionView.scrollToItem(
            at: IndexPath(item: 0, section: sectionIndex),
            at: .top,
            animated: true
        )
    }
}

extension AppHistory.Item {
    var thanksString: String? {
        guard credits.count > 0 else { return nil }
        return String.localizedStringWithFormat(
            LString.appHistoryThanksTemplate,
            credits.joined(separator: ", ")
        )
    }
}

extension LString {
    static let titleAppHistory = NSLocalizedString(
        "[AppHistory/title]",
        value: "What's New",
        comment: "Title of the app history (changelog) screen")

    static let appHistoryThanksTemplate = "Thanks, %@"
}
