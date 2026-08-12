//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

enum DatabaseCleanupFormatter {
    struct LegendColors {
        private static let palette: [UIColor] = [
            .systemOrange,
            .systemYellow,
            .systemTeal,
            .systemBlue,
            .systemGreen,
            .systemGray,
            .systemGray2,
        ]
        private static let fallback = UIColor.systemGray2
        private let colors: [DatabaseInventory.ContentType: UIColor]

        init(sortedContentTypes: [DatabaseInventory.ContentType]) {
            var colors = [DatabaseInventory.ContentType: UIColor]()
            for (index, contentType) in sortedContentTypes.enumerated() {
                colors[contentType] = Self.palette[index % Self.palette.count]
            }
            self.colors = colors
        }

        func get(for contentType: DatabaseInventory.ContentType) -> UIColor {
            return colors[contentType] ?? Self.fallback
        }
    }

    private static let byteCountFormatter: ByteCountFormatter = {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        formatter.allowsNonnumericFormatting = false
        formatter.includesUnit = true
        formatter.isAdaptive = true
        return formatter
    }()

    private static let kbCountFormatter: ByteCountFormatter = {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB]
        formatter.countStyle = .file
        formatter.allowsNonnumericFormatting = false
        formatter.includesUnit = true
        formatter.isAdaptive = true
        return formatter
    }()

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    private static let relativeDateFormatter = RelativeDateTimeFormatter()

    static func size(byteCount: Int) -> String {
        return byteCountFormatter.string(fromByteCount: Int64(byteCount))
    }

    static func sizeKB(byteCount: Int) -> String {
        return kbCountFormatter.string(fromByteCount: Int64(byteCount))
    }

    static func relativeDuration(months: Int) -> String {
        let components: DateComponents
        if months.isMultiple(of: 12) {
            components = DateComponents(year: months / 12)
        } else {
            components = DateComponents(month: months)
        }
        return relativeDateFormatter.localizedString(from: components)
    }

    static func duration(months: Int) -> String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = months.isMultiple(of: 12) ? [.year] : [.month]
        formatter.unitsStyle = .full
        let components = DateComponents(month: months)
        return formatter.string(from: components) ?? String(months)
    }

    static func overSizeLimit(byteCount: Int) -> String {
        let size = byteCountFormatter.string(fromByteCount: Int64(byteCount))
        return String.localizedStringWithFormat(LString.databaseCleanupOverSizeTemplate, size)
    }

    static func expiredDate(_ date: Date) -> String {
        return String.localizedStringWithFormat(
            LString.databaseCleanupExpiredDateTemplate,
            dateFormatter.string(from: date)
        )
    }

    static func expiredMoreThan(months: Int) -> String {
        assert(months > 0)
        return String.localizedStringWithFormat(
            LString.databaseCleanupExpiredEntriesDescriptionTemplate,
            relativeDuration(months: -months) // negating to ensure "ago"
        )
    }

    static func entriesOlderThan(months: Int) -> String {
        assert(months > 0)
        return String.localizedStringWithFormat(
            LString.databaseCleanupEntriesOlderThanTemplate,
            relativeDuration(months: -months) // negating to ensure "ago"
        )
    }
}

extension DatabaseCleanupService.Category {
    var actionTitle: String {
        switch self {
        case .recycleBin:
            return LString.databaseCleanupEmptyRecycleBin
        case .entryHistory:
            return LString.databaseCleanupDeleteEntryHistory
        case .historyAttachments:
            return LString.databaseCleanupDeleteHistoryAttachments
        case .unusedCustomIcons:
            return LString.databaseCleanupDeleteUnusedIcons
        case .largeCustomIcons:
            return LString.databaseCleanupDeleteLargeIcons
        case .largeAttachments:
            return LString.databaseCleanupDeleteLargeAttachments
        case .expiredEntries:
            return LString.databaseCleanupDeleteExpiredEntries
        case .pluginData:
            return LString.databaseCleanupDeletePluginData
        }
    }

    var title: String {
        switch self {
        case .recycleBin:
            return LString.databaseCleanupRecycleBinCategory
        case .entryHistory:
            return LString.databaseCleanupEntryHistoryCategory
        case .historyAttachments:
            return LString.databaseCleanupHistoryAttachmentsCategory
        case .unusedCustomIcons:
            return LString.databaseCleanupUnusedIconsCategory
        case .largeCustomIcons:
            return LString.databaseCleanupLargeIconsCategory
        case .largeAttachments:
            return LString.databaseCleanupLargeAttachmentsCategory
        case .expiredEntries:
            return LString.databaseCleanupExpiredEntriesCategory
        case .pluginData:
            return LString.databaseCleanupPluginDataCategory
        }
    }
}
