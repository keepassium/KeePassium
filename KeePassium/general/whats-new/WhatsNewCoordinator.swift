//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

final class WhatsNewCoordinator: BaseCoordinator {
    private static let version = "2.7"

    private let whatsNewVC: WhatsNewVC

    override init(router: NavigationRouter) {
        whatsNewVC = WhatsNewVC(features: Self.makeFeatures())
        super.init(router: router)
        whatsNewVC.delegate = self
    }

    override func start() {
        super.start()
        assert(_router.isEmpty, "Expected a dedicated modal router, its navbar will be hidden")
        _router.navigationController.setNavigationBarHidden(true, animated: false)
        _pushInitialViewController(whatsNewVC, animated: false)
    }

    static func makeAnnouncement(
        onDidPressShow: @escaping () -> Void,
        completion: @escaping () -> Void
    ) -> AnnouncementItem? {
        return nil

        if hasBeenShown() {
            return nil
        }

        return AnnouncementItem(
            id: "whatsNew",
            title: "\(AppInfo.name) \(version)",
            body: LString.WhatsNew.announcementMessage,
            image: UIImage.symbol(.wandAndStars),
            action: UIAction(
                title: LString.WhatsNew.titleWhatsNew,
                handler: { _ in
                    onDidPressShow()
                    markAsShown()
                    completion()
                }
            ),
            onDidPressClose: { _ in
                markAsShown()
                completion()
            }
        )
    }
}

extension WhatsNewCoordinator {
    private static var fullVersion: String { "\(version).0" }
    private static var shownVersionKey: String { "WhatsNewKit.\(fullVersion)" }

    private static func hasBeenShown() -> Bool {
        return UserDefaults.appGroupShared.string(forKey: shownVersionKey) != nil
    }

    private static func markAsShown() {
        UserDefaults.appGroupShared.set(fullVersion, forKey: shownVersionKey)
    }
}

extension WhatsNewCoordinator {
    private static func makeFeatures() -> [WhatsNewFeature] {
        let designSymbol: SymbolName
        if #available(iOS 26, *) {
            designSymbol = .circleOnSquare
        } else {
            designSymbol = .compassDrawing
        }

        return [
            WhatsNewFeature(
                symbol: designSymbol,
                title: NSLocalizedString(
                    "[WhatsNew/Feature/RounderCorners/title]",
                    value: "Rounder Corners",
                    comment: "Title of a feature highlight, a noun phrase. Refers to the even-more-rounded look of the latest iOS and macOS."
                    // swiftlint:disable:previous line_length
                ),
                subtitle: NSLocalizedString(
                    "[WhatsNew/Feature/RounderCorners/description]",
                    value: "Embrace the all-around design of the latest iOS and macOS.",
                    comment: "Description of a feature highlight, a call to action. 'All-around' is wordplay, meaning 'comprehensive' and 'rounded everywhere'; if untranslatable, use 'rounded'. 'Embrace' is a subtle joke: some users hate the new round design; if untranslatable, use 'meet' or 'discover'."
                    // swiftlint:disable:previous line_length
                )
            ),
            WhatsNewFeature(
                symbol: .fileProviderS3,
                title: NSLocalizedString(
                    "[WhatsNew/Feature/DirectS3/title]",
                    value: "Direct S3 Connections",
                    comment: "Title of a feature highlight, a noun phrase. Refers to connections to online storage directly from teh app, via S3 protocol. Keep 'S3' as-is."
                    // swiftlint:disable:previous line_length
                ),
                subtitle: NSLocalizedString(
                    "[WhatsNew/Feature/DirectS3/description]",
                    value: "Sync reliably with AWS, Cloudflare or your own object storage.",
                    comment: "Description of a feature highlight, a call to action. Keep 'AWS' and 'Cloudflare' as-is."
                )
            ),
            WhatsNewFeature(
                symbol: .databaseCleanup,
                title: NSLocalizedString(
                    "[WhatsNew/Feature/DatabaseCleanup/title]",
                    value: "Database Cleanup",
                    comment: "Title of a feature highlight, a noun phrase. Cleanup of a database."
                ),
                subtitle: NSLocalizedString(
                    "[WhatsNew/Feature/DatabaseCleanup/description]",
                    value: "Find out what takes up space and remove what’s no longer needed.",
                    comment: "Description of a feature highlight, a call to action."
                )
            ),
        ]
    }
}

extension WhatsNewCoordinator: WhatsNewVC.Delegate {
    func didPressContinue(in viewController: WhatsNewVC) {
        dismiss()
    }

    func didPressShowChangelog(in viewController: WhatsNewVC) {
        URLOpener(viewController).open(url: URL.AppHelp.changeLog)
    }
}

extension BaseCoordinator {
    internal func _showWhatsNew(in viewController: UIViewController) {
        let modalRouter = NavigationRouter.createModal(style: .formSheet)
        let whatsNewCoordinator = WhatsNewCoordinator(router: modalRouter)
        whatsNewCoordinator.start()
        addChildCoordinator(whatsNewCoordinator, onDismiss: nil)
        viewController.present(modalRouter, animated: true, completion: nil)
    }
}
