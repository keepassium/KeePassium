//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib

extension LString {
    static let titleDatabaseFileName = NSLocalizedString(
        "[DatabaseCreator/FileName/title]",
        value: "Database File Name",
        comment: "Title of an input field: name of the database file"
    )
    static let databaseFileNamePlaceholder = NSLocalizedString(
        "[DatabaseCreator/FileName/placeholder]",
        value: "e.g. MyPasswords",
        comment: "Placeholder for the file name of a new database."
    )
    static let defaultDatabaseFileName = NSLocalizedString(
        "[DatabaseCreator/FileName/default]",
        value: "MyPasswords",
        comment: "Default name for a new database."
    )
    static let orgRequiresStrongerDatabasePassword = NSLocalizedString(
        "[Database/Create/orgRequiresStronger]",
        value: "Your organization requires a more complex database password.",
        comment: "Notification for business users when they set up too weak database password."
    )
    static let databasePasswordTooWeak = NSLocalizedString(
        "[Database/Create/weakPasswordWarning]",
        value: "This password is easy to guess. Try entering a stronger one.",
        comment: "Notification when user sets up too weak a database password."
    )
}
