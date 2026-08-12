//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation

public final class DatabaseInventory {

    public enum ContentType: CaseIterable, Hashable {
        case groups
        case entries
        case entryHistory
        case attachments
        case recycleBin
        case customIcons
        case pluginData
    }

    public let estimatedSizes: [ContentType: Int]

    public let totalUncompressedByteCount: Int

    public init(database: Database) {
        self.estimatedSizes = Self.computeSizes(database: database)
        totalUncompressedByteCount = estimatedSizes.values.reduce(0, +)
    }

    public func sorted() -> [(contentType: ContentType, byteCount: Int)] {
        return ContentType.allCases
            .compactMap { contentType in
                let byteCount = estimatedSizes[contentType, default: 0]
                if byteCount > 0 {
                    return (contentType, byteCount)
                } else {
                    return nil
                }
            }
            .sorted { $0.byteCount > $1.byteCount }
    }

    private static func computeSizes(database: Database) -> [ContentType: Int] {
        let recycleBin = database.getBackupGroup(createIfMissing: false)

        var groupsSize = 0
        var entriesSize = 0
        var historyEntriesSize = 0
        var recycleBinSize = 0
        var pooledAttachmentSizeByKey: [AttachmentDedupKey: Int] = [:]
        var independentAttachmentSize = 0

        func processEntry(_ entry: Entry, isHistory: Bool, isInRecycleBin: Bool) {
            let size = entry.estimatedByteCount
            if isInRecycleBin {
                recycleBinSize += size
            } else {
                if isHistory {
                    historyEntriesSize += size
                } else {
                    entriesSize += size
                }
            }
            entry.attachments.forEach { attachment in
                if let key = AttachmentDedupKey.make(for: attachment) {
                    pooledAttachmentSizeByKey[key] = attachment.estimatedByteCount
                } else {
                    independentAttachmentSize += attachment.estimatedByteCount
                }
            }

            guard let entry2 = entry as? Entry2 else { return }
            if isHistory {
                assert(entry2.history.isEmpty, "Unexpected history in a history entry")
            } else {
                entry2.history.forEach { historyEntry in
                    processEntry(historyEntry, isHistory: true, isInRecycleBin: isInRecycleBin)
                }
            }
        }

        func processGroup(_ group: Group, parentIsInRecycleBin: Bool) {
            let isInRecycleBin = parentIsInRecycleBin || group === recycleBin
            let size = group.estimatedByteCount
            if isInRecycleBin && group !== recycleBin {
                recycleBinSize += size
            } else {
                groupsSize += size
            }
            group.entries.forEach { entry in
                processEntry(entry, isHistory: false, isInRecycleBin: isInRecycleBin)
            }
            group.groups.forEach { subgroup in
                processGroup(subgroup, parentIsInRecycleBin: isInRecycleBin)
            }
        }

        guard let root = database.root else {
            assertionFailure("Database has no root group")
            Diag.warning("The database is empty")
            return [:]
        }
        processGroup(root, parentIsInRecycleBin: false)

        var result: [ContentType: Int] = [
            .groups: groupsSize,
            .entries: entriesSize,
            .entryHistory: historyEntriesSize,
            .attachments: pooledAttachmentSizeByKey.values.reduce(0, +) + independentAttachmentSize,
            .recycleBin: recycleBinSize,
        ]
        if let db2 = database as? Database2 {
            result[.customIcons] = db2.customIcons.reduce(0) { $0 + $1.estimatedByteCount }
            result[.pluginData] = db2.meta.customData.estimatedByteCount
        }
        return result
    }
}
