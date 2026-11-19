//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib

extension LString {
    static let actionUnlockDatabase = NSLocalizedString(
        "[DatabaseUnlocker/Unlock/action]",
        value: "Unlock",
        comment: "Action that opens the database using the provided master key."
    )
    static let statusUnlockingDatabase = NSLocalizedString(
        "[DatabaseUnlocker/Unlocking/status]",
        value: "Unlocking…",
        comment: "Status message: the database is being opened."
    )
    static let statusDatabaseReady = NSLocalizedString(
        "[DatabaseUnlocker/Ready/status]",
        value: "Ready",
        comment: "Notification shown when the database has been successfully opened."
    )
    static let rememberedKeyTitle = NSLocalizedString(
        "[DatabaseUnlocker/RememberedKey/title]",
        value: "Ready to unlock",
        comment: "Status message: the database can be unlocked with a previously stored master key."
    )
    static let rememberedKeyDescription = NSLocalizedString(
        "[DatabaseUnlocker/RememberedKey/description]",
        value: "Using remembered master key",
        comment: "Shown under 'Ready to unlock': the database will open using a previously saved master key."
    )
    static let actionForgetMasterKey = NSLocalizedString(
        "[DatabaseUnlocker/RememberedKey/Forget/action]",
        value: "Forget master key",
        comment: "Action that erases the remembered master key."
    )
    static let keyFileSelected = NSLocalizedString(
        "[DatabaseUnlocker/KeyFile/Hidden/title]",
        value: "Key file selected",
        comment: "Status message, shown in place of the key file name when the latter is hidden."
    )
    static let toggleShowKeyFile = NSLocalizedString(
        "[DatabaseUnlocker/KeyFile/ShowName/action]",
        value: "Show key file name",
        comment: "On/off toggle that reveals/hides the name of the selected key file."
    )
    static let hardwareKeySelected = NSLocalizedString(
        "[DatabaseUnlocker/HardwareKey/Hidden/title]",
        value: "Hardware key selected",
        comment: "Status message, shown in place of the hardware key name when the latter is hidden."
    )
    static let toggleShowHardwareKey = NSLocalizedString(
        "[DatabaseUnlocker/HardwareKey/ShowName/action]",
        value: "Show hardware key details",
        comment: "On/off toggle that reveals/hides details of the selected hardware key."
    )
    static let titleAdvancedUnlockOptions = NSLocalizedString(
        "[DatabaseUnlocker/AdvancedOptions/title]",
        value: "Advanced options",
        comment: "Title of a menu with database master key options intended for expert users."
    )
}
