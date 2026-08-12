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
    static let databaseCleanupTitle = NSLocalizedString(
        "[Database/Cleanup/title]",
        value: "Database Cleanup",
        comment: "Title of the database cleanup tool"
    )
    static let databaseCleanupRecommended = NSLocalizedString(
        "[Database/Cleanup/Recommended/header]",
        value: "Recommended",
        comment: "Section header: recommended actions in the database cleanup tool"
    )
    static let databaseCleanupAdvanced = NSLocalizedString(
        "[Database/Cleanup/Advanced/header]",
        value: "Advanced",
        comment: "Section header: expert-level actions in the database cleanup tool"
    )
    static let databaseCleanupUncompressedFootnote = NSLocalizedString(
        "[Database/Cleanup/Size/footnote]",
        value: "Sizes reflect uncompressed data. The saved file is compressed, so actual savings may be smaller.",
        comment: "Explanation of database cleanup size estimates"
    )
    static let databaseCleanupOverlappingFootnote = NSLocalizedString(
        "[Database/Cleanup/Overlap/footnote]",
        value: "Cleanup steps run in the listed order, and each size reflects the steps before it. For example, emptying the Recycle Bin can also delete some attachments and leave more icons unused. All sizes refer to uncompressed data.",
        comment: "Explanation on the database cleanup review screen"
    )
    static let databaseCleanupUncompressedDataSize = NSLocalizedString(
        "[Database/Cleanup/Size/uncompressed]",
        value: "Uncompressed data size",
        comment: "Title for uncompressed database file contents"
    )
    static let databaseCleanupCompressedTemplate = NSLocalizedString(
        "[Database/Cleanup/Size/compressed]",
        value: "%@ compressed",
        comment: "Current compressed database file size [size: String]"
    )
    static let databaseCleanupSaveUpToTemplate = NSLocalizedString(
        "[Database/Cleanup/Size/saveUpTo]",
        value: "Save up to %@",
        comment: "Status: potential database cleanup savings (example: 'Save up to 2.5 MB') [size: String]"
    )
    static let databaseCleanupNothingToDelete = NSLocalizedString(
        "[Database/Cleanup/Size/nothing]",
        value: "Nothing to delete",
        comment: "Status: potential cleanup savings are zero"
    )

    static let databaseCleanupEmptyRecycleBin = NSLocalizedString(
        "[Database/Cleanup/RecycleBin/action]",
        value: "Empty Recycle Bin",
        comment: "Database cleanup action"
    )
    static let databaseCleanupRecycleBinCategory = NSLocalizedString(
        "[Database/Cleanup/RecycleBin/category]",
        value: "Recycle Bin",
        comment: "Database cleanup category"
    )

    static let databaseCleanupDeleteEntryHistory = NSLocalizedString(
        "[Database/Cleanup/History/action]",
        value: "Delete Entry History",
        comment: "Database cleanup action"
    )
    static let databaseCleanupEntryHistoryDescription = NSLocalizedString(
        "[Database/Cleanup/History/description]",
        value: "Deletes old revisions of entries. Does not affect current data.",
        comment: "Description of the 'Delete Entry History' action"
    )
    static let databaseCleanupEntryHistoryCategory = NSLocalizedString(
        "[Database/Cleanup/History/cateogry]",
        value: "Entry History",
        comment: "Database cleanup category"
    )
    static let databaseCleanupOlderThan = NSLocalizedString(
        "[Database/Cleanup/History/age]",
        value: "Older Than",
        comment: "Entry history age threshold. Context: 'Delete entry history / Older than: 30 days'"
    )

    static let databaseCleanupDeleteHistoryAttachments = NSLocalizedString(
        "[Database/Cleanup/HistoryAttachments/action]",
        value: "Delete History Attachments",
        comment: "Database cleanup action"
    )
    static let databaseCleanupHistoryAttachmentsCategory = NSLocalizedString(
        "[Database/Cleanup/HistoryAttachments/category]",
        value: "History Attachments",
        comment: "Database cleanup category"
    )
    static let databaseCleanupHistoryAttachmentsDescription = NSLocalizedString(
        "[Database/Cleanup/HistoryAttachments/description]",
        value: "Deletes attachments only from old revisions of entries. Current attachments will remain intact.",
        comment: "Description of database cleanup option"
    )

    static let databaseCleanupDeleteUnusedIcons = NSLocalizedString(
        "[Database/Cleanup/UnusedIcons/action]",
        value: "Delete Unused Custom Icons",
        comment: "Database cleanup action"
    )
    static let databaseCleanupUnusedIconsCategory = NSLocalizedString(
        "[Database/Cleanup/UnusedIcons/category]",
        value: "Unused Custom Icons",
        comment: "Database cleanup category"
    )
    static let databaseCleanupDeleteLargeIcons = NSLocalizedString(
        "[Database/Cleanup/LargeIcons/action]",
        value: "Delete Large Custom Icons",
        comment: "Database cleanup action"
    )
    static let databaseCleanupLargeIconsCategory = NSLocalizedString(
        "[Database/Cleanup/LargeIcons/category]",
        value: "Large Custom Icons",
        comment: "Database cleanup category"
    )
    static let databaseCleanupLargeIconsDescription = NSLocalizedString(
        "[Database/Cleanup/LargeIcons/description]",
        value: "Currently used custom icons will be replaced with standard in-app icons.",
        comment: "Description of database cleanup option"
    )

    static let databaseCleanupDeleteLargeAttachments = NSLocalizedString(
        "[Database/Cleanup/LargeAttachments/action]",
        value: "Delete Large Attachments",
        comment: "Database cleanup action"
    )
    static let databaseCleanupLargeAttachmentsCategory = NSLocalizedString(
        "[Database/Cleanup/LargeAttachments/category]",
        value: "Large Attachments",
        comment: "Database cleanup category"
    )
    static let databaseCleanupDeleteLargeAttachmentsDescription = NSLocalizedString(
        "[Database/Cleanup/LargeAttachments/description]",
        value: "Warning! Deletes current attachments. Make sure you have a backup.",
        comment: "Description of a database cleanup action"
    )

    static let databaseCleanupDeleteExpiredEntries = NSLocalizedString(
        "[Database/Cleanup/ExpiredEntries/action]",
        value: "Delete Expired Entries",
        comment: "Database cleanup action"
    )
    static let databaseCleanupExpiredEntriesCategory = NSLocalizedString(
        "[Database/Cleanup/ExpiredEntries/category]",
        value: "Expired Entries",
        comment: "Database cleanup category"
    )
    static let databaseCleanupExpiredEntriesDescriptionTemplate = NSLocalizedString(
        "[Database/Cleanup/ExpiredEntries/description]",
        value: "Expired more than %@",
        comment: "Description of expired entries (plural only). Example: 'Expired Entries / Expired more than: 30 days ago' [relativeDate: String]"
    )
    static let databaseCleanupExpiredMoreThan = NSLocalizedString(
        "[Database/Cleanup/ExpiredEntries/age]",
        value: "Expired More Than",
        comment: "Expired entry age threshold. Example: 'Delete Expired Entries / Expired More Than: 30 days'"
    )

    static let databaseCleanupDeletePluginData = NSLocalizedString(
        "[Database/Cleanup/PluginData/action]",
        value: "Delete Plugin Data",
        comment: "Database cleanup action"
    )
    static let databaseCleanupPluginDataCategory = NSLocalizedString(
        "[Database/Cleanup/PluginData/category]",
        value: "Plugin Data",
        comment: "Database cleanup category"
    )
    static let databaseCleanupPluginDataDescription = NSLocalizedString(
        "[Database/Cleanup/PluginData/description]",
        value: "May affect KeePass plugins that store their settings in this database.",
        comment: "Description of database cleanup option"
    )

    static let databaseCleanupSizeLimit = NSLocalizedString(
        "[Database/Cleanup/SizeLimit/title]",
        value: "Size Limit",
        comment: "Database cleanup size threshold. Example: 'Delete Large Attachments / Size Limit: 100 KB'"
    )
    static let databaseCleanupEntriesOlderThanTemplate = NSLocalizedString(
        "[Database/Cleanup/Review/olderThan]",
        value: "Older than %@",
        comment: "Entry history cleanup threshold. Example: 'Delete Entry History / Older than 30 days' [duration: String]"
    )

    static let databaseCleanupItemsToBeDeleted = NSLocalizedString(
        "[Database/Cleanup/ItemsToBeDeleted/title]",
        value: "Items To Be Deleted",
        comment: "Title for items to be affected by database cleanup. Example: 'Items To Be Deleted: 1 item'"
    )
    static let databaseCleanupItemsToBeDeletedNone = NSLocalizedString(
        "[Database/Cleanup/ItemsToBeDeleted/none]",
        value: "None",
        comment: "Title for 'zero items' to be affected by database cleanup. Example: 'Items To Be Deleted: None'"
    )
    static let databaseCleanupReviewChanges = NSLocalizedString(
        "[Database/Cleanup/Review/action]",
        value: "Review Changes",
        comment: "Action to review selected database cleanup operations"
    )
    static let databaseCleanupReviewTitle = NSLocalizedString(
        "[Database/Cleanup/Review/title]",
        value: "Review Changes",
        comment: "Title of database cleanup review screen"
    )

    static let databaseCleanupBackupNotice = NSLocalizedString(
        "[Database/Cleanup/Review/backupNotice]",
        value: "A backup copy of the current file will be kept before any changes are made.",
        comment: "Database cleanup safety notice"
    )
    static let databaseCleanupBackupToggle = NSLocalizedString(
        "[Database/Cleanup/Review/backupToggle]",
        value: "Back Up Database Before Cleanup",
        comment: "Toggle to create a backup copy of the database before cleanup"
    )
    static let databaseCleanupConfirm = NSLocalizedString(
        "[Database/Cleanup/Confirm/action]",
        value: "Clean Up Database",
        comment: "Action: confirm database clean up operation"
    )
    static let databaseCleanupTotalSavings = NSLocalizedString(
        "[Database/Cleanup/Review/totalSavings]",
        value: "Total Savings",
        comment: "Title: projected database size after cleanup [current size, resulting size]"
    )
    static let databaseCleanupExpiredDateTemplate = NSLocalizedString(
        "[Database/Cleanup/ExpiredEntries/date]",
        value: "Expired %@",
        comment: "Expired entry date [date: String]"
    )
    static let databaseCleanupOverSizeTemplate = NSLocalizedString(
        "[Database/Cleanup/SizeLimit/value]",
        value: "Over %@",
        comment: "Database cleanup size threshold [size: String]"
    )
}
// swiftlint:enable line_length
