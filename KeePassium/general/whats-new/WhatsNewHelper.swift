//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit
import WhatsNewKit

final class WhatsNewHelper {
    private static let version = WhatsNew.Version(stringLiteral: "2.6")
    private static let versionStore = UserDefaultsWhatsNewVersionStore(userDefaults: .appGroupShared)

    static func makeAnnouncement(
        presenter: UIViewController,
        completion: @escaping () -> Void
    ) -> AnnouncementItem? {
        guard let whatsNew = getWhatsNew() else {
            return nil
        }

        return AnnouncementItem(
            title: "\(AppInfo.name) \(version.formatted)",
            body: LString.WhatsNew.announcementMessage,
            image: UIImage.symbol(.wandAndStars),
            action: UIAction(
                title: LString.WhatsNew.titleWhatsNew,
                handler: { [weak presenter] _ in
                    guard let presenter else { return }
                    showFullPage(whatsNew, presenter: presenter)
                    versionStore.save(presentedVersion: version)
                    completion()
                }
            ),
            onDidPressClose: { _ in
                versionStore.save(presentedVersion: version)
                completion()
            }
        )
    }

    private static func showFullPage(_ whatsNew: WhatsNew, presenter: UIViewController) {
        let whatsNewController = WhatsNewViewController(
            whatsNew: whatsNew,
            layout: .init(
                footerPrimaryActionButtonCornerRadius: 10,
            )
        )
        whatsNewController.modalPresentationStyle = .formSheet
        presenter.present(whatsNewController, animated: true)
    }

    private static func getWhatsNew() -> WhatsNew? {
        return nil
        if versionStore.hasPresented(version) {
            return nil

        let designSymbol: SymbolName
        if #available(iOS 26, *) {
            designSymbol = .circleOnSquare
        } else {
            designSymbol = .compassDrawing
        }

        let features: [WhatsNew.Feature] = [
            .init(
                image: .init(systemName: designSymbol.rawValue),
                title: .init(NSLocalizedString(
                    "[WhatsNew/Feature/RounderCorners/title]",
                    value: "Rounder Corners",
                    comment: "Title of a feature highlight, a noun phrase. Refers to the even-more-rounded look of the latest iOS and macOS."
                    // swiftlint:disable:previous line_length
                )),
                subtitle: .init(NSLocalizedString(
                    "[WhatsNew/Feature/RounderCorners/description]",
                    value: "Embrace the all-around design of the latest iOS and macOS.",
                    comment: "Description of a feature highlight, a call to action. 'All-around' is wordplay, meaning 'comprehensive' and 'rounded everywhere'; if untranslatable, use 'rounded'. 'Embrace' is a subtle joke: some users hate the new round design; if untranslatable, use 'meet' or 'discover'."
                    // swiftlint:disable:previous line_length
                ))
            ),
            .init(
                image: .init(name: SymbolName.fileProviderS3.rawValue),
                title: .init(NSLocalizedString(
                    "[WhatsNew/Feature/DirectS3/title]",
                    value: "Direct S3 Connections",
                    comment: "Title of a feature highlight, a noun phrase. Refers to connections to online storage directly from teh app, via S3 protocol. Keep 'S3' as-is."
                    // swiftlint:disable:previous line_length
                )),
                subtitle: .init(NSLocalizedString(
                    "[WhatsNew/Feature/DirectS3/description]",
                    value: "Sync reliably with AWS, Cloudflare or your own object storage.",
                    comment: "Description of a feature highlight, a call to action. Keep 'AWS' and 'Cloudflare' as-is."
                ))
            ),
            .init(
                image: .init(systemName: SymbolName.databaseCleanup.rawValue),
                title: .init(NSLocalizedString(
                    "[WhatsNew/Feature/DatabaseCleanup/title]",
                    value: "Database Cleanup",
                    comment: "Title of a feature highlight, a noun phrase. Cleanup of a database."
                )),
                subtitle: .init(NSLocalizedString(
                    "[WhatsNew/Feature/DatabaseCleanup/description]",
                    value: "Find out what takes up space and remove what’s no longer needed.",
                    comment: "Description of a feature highlight, a call to action."
                ))
            ),
        ]

        return WhatsNew(
            version: Self.version,
            title: WhatsNew.Title(text: .init(LString.WhatsNew.fullTitle)),
            features: features,
            primaryAction: WhatsNew.PrimaryAction(
                title: .init(LString.actionContinue),
                hapticFeedback: .notification(.success)
            ),
            secondaryAction: WhatsNew.SecondaryAction(
                title: .init(LString.WhatsNew.titleFullChangelog),
                action: .openURL(URL.AppHelp.changeLog)
            )
        )
    }
}

extension WhatsNew.Version {
    var formatted: String {
        "\(major).\(minor)"
    }
}

extension LString {
    enum WhatsNew {
        static let fullTitle = NSLocalizedString(
            "[WhatsNew/fullTitle]",
            bundle: Bundle.main,
            value: "What's New in KeePassium",
            comment: "Full title for release highlights"
        )
        static let announcementMessage = NSLocalizedString(
            "[WhatsNew/Announcement/body]",
            bundle: Bundle.main,
            value: "Discover new features and improvements in KeePassium.",
            comment: "Call to action in What's New announcement"
        )
        static let titleWhatsNew = NSLocalizedString(
            "[WhatsNew/Announcement/button]",
            bundle: Bundle.main,
            value: "What's New",
            comment: "Button which opens the What's New screen."
        )
        static let titleFullChangelog = NSLocalizedString(
            "[WhatsNew/FullChangelog/title]",
            bundle: Bundle.main,
            value: "Detailed Changelog",
            comment: "Title of the detailed history of app changes over time."
        )
    }
}
