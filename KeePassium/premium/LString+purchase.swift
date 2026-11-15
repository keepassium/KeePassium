//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib

// swiftlint:disable line_length
extension LString {
    static let errorNoPurchasesAvailable = NSLocalizedString(
        "[Premium/Upgrade] Hmm, there are no upgrades available. This should not happen, please contact support.",
        value: "Hmm, there are no upgrades available. This should not happen, please contact support.",
        comment: "Error message: AppStore returned no available in-app purchase options"
    )
    static let actionManageSubscriptions = NSLocalizedString(
        "[Premium/ManageSubscriptions/action]",
        value: "Manage subscriptions",
        comment: "Action: open AppStore subscription management page"
    )

    static let statusContactingAppStore = NSLocalizedString(
        "[Premium/Upgrade/Progress] Contacting AppStore...",
        value: "Contacting AppStore...",
        comment: "Status message when downloading available in-app purchases"
    )
    static let statusPurchasing = NSLocalizedString(
        "[Premium/Upgrade/Progress] Purchasing...",
        value: "Purchasing...",
        comment: "Status: in-app purchase started"
    )
    static let statusDeferredPurchase = NSLocalizedString(
        "[Premium/Upgrade/Deferred/text] Thank you! You can use KeePassium while purchase is awaiting approval.",
        value: "Thank you! You can use KeePassium while purchase is awaiting approval.",
        comment: "Message shown when in-app purchase is deferred until approval (parental or corporate)."
    )

    static let titlePurchaseSuccess = NSLocalizedString(
        "[Premium/Upgrade/Success/thankYou]",
        value: "Thank you for the purchase!",
        comment: "Message shown after buying or subscribing."
    )
    static let messageCancelOldSubscriptions = NSLocalizedString(
        "[Premium/Upgrade/cancelOngoingSubscription]",
        value: "Please check if you need to cancel your old subscription.",
        comment: "Message shown after buying a lifetime version."
    )

    static let titlePurchaseRestored = NSLocalizedString(
        "[Premium/Upgrade/Restored/title] Purchase Restored",
        value: "Purchase Restored",
        comment: "Title of the message shown after in-app purchase was successfully restored"
    )
    static let purchaseRestored = NSLocalizedString(
        "[Premium/Upgrade/Restored/text] Upgrade successful, enjoy the app!",
        value: "Upgrade successful, enjoy the app!",
        comment: "Text of the message shown after in-app purchase was successfully restored"
    )
    static let errorNoPreviousPurchaseToRestore = NSLocalizedString(
        "[Premium/Upgrade/RestoreFailed/text] No previous purchase could be restored.",
        value: "No previous purchase could be restored.",
        comment: "Text of an error message: there were no in-app purchases that can be restored"
    )
}
// swiftlint:enable line_length
