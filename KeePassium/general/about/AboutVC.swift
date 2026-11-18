//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import KeePassiumLib
import UIKit

protocol AboutDelegate: AnyObject {
    func didPressContactSupport(at popoverAnchor: PopoverAnchor, in viewController: AboutVC)
    func didPressWriteReview(in viewController: AboutVC)
    func didPressOpenURL(_ url: URL, in viewController: AboutVC)
}

final class AboutVC: BaseListViewController<AboutVC.Section, AboutVC.Item> {
    enum Section: ListSection {
        case appTitle
        case feedback
        case privacyPolicy
        case credits
        case troubleshooting

        var header: String? {
            switch self {
            case .appTitle: return nil
            case .feedback: return LString.About.feedbackSectionTitle
            case .privacyPolicy: return LString.About.titlePrivacyPolicy
            case .credits: return LString.About.creditsSectionTitle
            case .troubleshooting: return "Troubleshooting"
            }
        }
        var footer: String? { nil }
    }

    enum Item: Hashable {
        case appTitle
        case contactSupport
        case writeReview
        case privacyPolicy
        case credit(index: Int)
        case acceptAutoFillInput
    }

    weak var delegate: AboutDelegate?

    private let credits = Credits.all
    private var titleCellRegistration: UICollectionView.CellRegistration<AboutTitleCell, AboutTitleCell.Config>!

    override func _setupDataSource() {
        titleCellRegistration = AboutTitleCell.makeRegistration()
        super._setupDataSource()
    }

    override func refresh() {
        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        snapshot.appendSections([.appTitle])
        snapshot.appendItems([.appTitle])
        snapshot.appendSections([.feedback])
        snapshot.appendItems([.contactSupport, .writeReview])
        snapshot.appendSections([.privacyPolicy])
        snapshot.appendItems([.privacyPolicy])
        snapshot.appendSections([.credits])
        snapshot.appendItems(credits.indices.map { Item.credit(index: $0) })
        snapshot.appendSections([.troubleshooting])
        snapshot.appendItems([.acceptAutoFillInput])
        snapshot.reconfigureItems(snapshot.itemIdentifiers)
        _dataSource.apply(snapshot, animatingDifferences: false)
    }

    override func _dequeueCell(
        for item: Item,
        at indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell? {
        let cv = collectionView
        switch item {
        case .appTitle:
            var versionParts = ["v\(AppInfo.version).\(AppInfo.build)"]
            if Settings.current.isTestEnvironment {
                versionParts.append("beta")
            } else if BusinessModel.type == .prepaid {
                versionParts.append("Pro")
            }
            let config = AboutTitleCell.Config(
                appName: AppInfo.name,
                version: versionParts.joined(separator: " "),
                copyright: LString.copyrightNotice
            )
            return cv.dequeueConfiguredReusableCell(using: titleCellRegistration, for: indexPath, item: config)
        case .contactSupport:
            let config = BasicCell.Config(
                title: LString.actionContactSupport,
                subtitle: SupportEmailComposer.getSupportEmail(),
                image: .symbol(.at),
                fixedAccessories: [.disclosureIndicator()],
                handler: { [weak self] in
                    guard let self else { return }
                    let popoverAnchor = _collectionView.popoverAnchor(at: indexPath)
                    delegate?.didPressContactSupport(at: popoverAnchor, in: self)
                }
            )
            return cv.dequeueConfiguredReusableCell(using: _basicCellRegistration, for: indexPath, item: config)
        case .writeReview:
            let config = BasicCell.Config(
                title: LString.About.writeReviewTitle,
                subtitle: LString.About.writeReviewSubtitle,
                image: .symbol(.handThumbsUp),
                fixedAccessories: [.disclosureIndicator()],
                handler: { [weak self] in
                    guard let self else { return }
                    delegate?.didPressWriteReview(in: self)
                }
            )
            return cv.dequeueConfiguredReusableCell(using: _basicCellRegistration, for: indexPath, item: config)
        case .privacyPolicy:
            let policyText: String
            if Settings.current.isNetworkAccessAllowed {
                policyText = LString.About.onlinePrivacyPolicyText
            } else {
                policyText = LString.About.offlinePrivacyPolicyText
            }
            let config = BasicCell.Config(
                title: policyText,
                fixedAccessories: [.externalLink()],
                handler: { [weak self] in
                    guard let self else { return }
                    let url = URL.AppHelp.currentPrivacyPolicy
                    delegate?.didPressOpenURL(url, in: self)
                }
            )
            return cv.dequeueConfiguredReusableCell(using: _basicCellRegistration, for: indexPath, item: config)
        case .credit(let index):
            let credit = credits[index]
            var handler: BasicCell.Handler?
            var accessories = [UICellAccessory]()
            if let url = credit.url {
                accessories.append(.externalLink())
                handler = { [weak self] in
                    guard let self else { return }
                    delegate?.didPressOpenURL(url, in: self)
                }
            }
            let config = BasicCell.Config(
                title: credit.title,
                subtitle: credit.license.title,
                fixedAccessories: accessories,
                handler: handler
            )
            return cv.dequeueConfiguredReusableCell(using: _basicCellRegistration, for: indexPath, item: config)
        case .acceptAutoFillInput:
            let title = "Accept input from AutoFill providers"
            let config = ToggleCell.Config(
                title: title,
                isOn: Settings.current.acceptAutoFillInput,
                handler: { config in
                    Settings.current.acceptAutoFillInput = config.isOn
                    Diag.info("Accept input from AutoFill providers: \(config.isOn)")
                }
            )
            return cv.dequeueConfiguredReusableCell(using: _toggleCellRegistration, for: indexPath, item: config)
        }
    }
}
