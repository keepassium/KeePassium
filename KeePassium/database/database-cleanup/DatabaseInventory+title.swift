//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib

extension DatabaseInventory.ContentType {
    var title: String {
        switch self {
        case .groups:
            return LString.databaseInventoryContentTypeGroups
        case .entries:
            return LString.databaseInventoryContentTypeEntries
        case .entryHistory:
            return LString.databaseInventoryContentTypeHistory
        case .attachments:
            return LString.databaseInventoryContentTypeAttachments
        case .recycleBin:
            return LString.databaseInventoryContentTypeRecycleBin
        case .customIcons:
            return LString.databaseInventoryContentTypeIcons
        case .pluginData:
            return LString.databaseInventoryContentTypePluginData
        }
    }
}

extension LString {
    static let databaseInventoryContentTypeEntries = NSLocalizedString(
        "[Database/Inventory/ContentType/entries]",
        value: "Entries",
        comment: "Database content type"
    )
    static let databaseInventoryContentTypeGroups = NSLocalizedString(
        "[Database/Inventory/ContentType/groups]",
        value: "Groups",
        comment: "Database content type"
    )
    static let databaseInventoryContentTypeHistory = NSLocalizedString(
        "[Database/Inventory/ContentType/history]",
        value: "History Entries",
        comment: "Database content type: old revisions of an entry"
    )
    static let databaseInventoryContentTypeAttachments = NSLocalizedString(
        "[Database/Inventory/ContentType/attachments]",
        value: "Attachments",
        comment: "Database content type: files attached to an entry"
    )
    static let databaseInventoryContentTypeRecycleBin = NSLocalizedString(
        "[Database/Inventory/ContentType/recycleBin]",
        value: "Recycle Bin",
        comment: "Database content type: items in Recycle Bin group"
    )
    static let databaseInventoryContentTypeIcons = NSLocalizedString(
        "[Database/Inventory/ContentType/icons]",
        value: "Custom Icons",
        comment: "Database content type"
    )
    static let databaseInventoryContentTypePluginData = NSLocalizedString(
        "[Database/Inventory/ContentType/pluginData]",
        value: "Plugin Data",
        comment: "Database content type: data from third-party plugins"
    )
}
