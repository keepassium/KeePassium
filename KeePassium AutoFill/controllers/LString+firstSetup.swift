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
    static let titleAutoFillSetup = NSLocalizedString(
        "[AutoFill/Setup/title]",
        value: "AutoFill Setup",
        comment: "Title of the screen shown when AutoFill is launched without any databases."
    )
    static let autoFillSetupMessage = NSLocalizedString(
        "[AutoFill/Setup/message]",
        value: "Please re-add databases and key files you want to use with the AutoFill feature.",
        comment: "Shown when AutoFill is launched without any databases. Files added in the main app are not available in AutoFill."
    )
    static let actionAddDatabase = NSLocalizedString(
        "[AutoFill/Setup/AddDatabase/action]",
        value: "Add Database",
        comment: "Action that adds an existing database file to AutoFill."
    )
    static let autoFillSetupFooterMessage = NSLocalizedString(
        "[AutoFill/Setup/footer]",
        value: "The AutoFill cannot automatically access the files you already have in the main KeePassium app.\n\nWhy? Behind the scenes, the system treats AutoFill as a separate app, independent from the main KeePassium process. For security reasons, an app cannot simply access any external files – unless you explicitly link these files to that app. Thus the system guarantees that the app can only access the few files you allowed it to.\n\nAs a result, both AutoFill and the main KeePassium app need to be given their own permissions for each external file. Luckily, this is a one-time procedure.",
        comment: ""
    )
}
// swiftlint:enable line_length
