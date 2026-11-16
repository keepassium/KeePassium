//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib

extension LString {
    static let fieldNewPassword = NSLocalizedString(
        "[Database/ChangeKey/newPassword/placeholder]",
        value: "New Password",
        comment: "Placeholder for entering the new master password of the database."
    )
    static let passwordsDoNotMatch = NSLocalizedString(
        "[Database/ChangeKey/passwordMismatch]",
        value: "Passwords do not match.",
        comment: "Error shown when the new database password and its repeated entry differ."
    )
}
