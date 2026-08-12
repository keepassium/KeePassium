//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import Foundation

public struct DatabaseCleanupOptions: Equatable {
    public var emptyRecycleBin = true

    public var deleteEntryHistory = true
    public var historyAgeMonths = 6

    public var deleteHistoryAttachments = true

    public var deleteUnusedCustomIcons = true

    public var deleteLargeCustomIcons = false
    public var iconSizeThreshold = 10_000

    public var deleteLargeAttachments = false
    public var attachmentSizeThreshold = 100_000

    public var deleteExpiredEntries = true
    public var expiredAgeMonths = 12

    public var deletePluginData = false

    public var shouldBackupBeforeCleanup = true

    public init() { }

    mutating func disableAllCategories() {
        DatabaseCleanupService.Category.allCases.forEach {
            setEnabled(false, for: $0)
        }
    }

    public mutating func setEnabled(_ isEnabled: Bool, for category: DatabaseCleanupService.Category) {
        switch category {
        case .recycleBin:
            emptyRecycleBin = isEnabled
        case .entryHistory:
            deleteEntryHistory = isEnabled
        case .historyAttachments:
            deleteHistoryAttachments = isEnabled
        case .unusedCustomIcons:
            deleteUnusedCustomIcons = isEnabled
        case .largeCustomIcons:
            deleteLargeCustomIcons = isEnabled
        case .largeAttachments:
            deleteLargeAttachments = isEnabled
        case .expiredEntries:
            deleteExpiredEntries = isEnabled
        case .pluginData:
            deletePluginData = isEnabled
        }
    }

    public func isEnabled(_ category: DatabaseCleanupService.Category) -> Bool {
        switch category {
        case .recycleBin:
            return emptyRecycleBin
        case .entryHistory:
            return deleteEntryHistory
        case .historyAttachments:
            return deleteHistoryAttachments
        case .unusedCustomIcons:
            return deleteUnusedCustomIcons
        case .largeCustomIcons:
            return deleteLargeCustomIcons
        case .largeAttachments:
            return deleteLargeAttachments
        case .expiredEntries:
            return deleteExpiredEntries
        case .pluginData:
            return deletePluginData
        }
    }
}
