//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation

public final class DatabaseCleanupService {

    public enum Category: Int, CaseIterable, Hashable {
        case recycleBin
        case entryHistory
        case expiredEntries
        case historyAttachments
        case unusedCustomIcons
        case largeCustomIcons
        case largeAttachments
        case pluginData

        public func isApplicable(to database: Database) -> Bool {
            switch self {
            case .recycleBin, .expiredEntries, .largeAttachments:
                return true
            case .entryHistory, .historyAttachments, .unusedCustomIcons, .largeCustomIcons, .pluginData:
                return database is Database2
            }
        }
    }

    public struct Estimate {
        public let category: Category
        public let itemCount: Int
        public let reclaimedByteCount: Int
    }

    public struct Report {
        public let standaloneEstimates: [Estimate]

        public let selectedEstimates: [Estimate]

        public let selectedByteCount: Int

        public let unusedIcons: [IconItem]

        public let largeIcons: [IconItem]

        public let largeAttachments: [AttachmentItem]

        public let expiredEntries: [ExpiredEntryItem]

        fileprivate let plan: Plan

        public func standaloneEstimate(for category: Category) -> Estimate {
            return Self.estimate(for: category, in: standaloneEstimates)
        }

        public func selectedEstimate(for category: Category) -> Estimate {
            return Self.estimate(for: category, in: selectedEstimates)
        }

        private static func estimate(for category: Category, in estimates: [Estimate]) -> Estimate {
            return estimates.first(where: { $0.category == category })
                ?? Estimate(category: category, itemCount: 0, reclaimedByteCount: 0)
        }
    }

    public struct IconItem {
        public let icon: CustomIcon2
        public let byteCount: Int
    }

    public struct AttachmentItem {
        public let entry: Entry
        public let name: String
        public let byteCount: Int
    }

    public struct ExpiredEntryItem {
        public let entry: Entry
        public let expiryTime: Date
        public let byteCount: Int
    }

    fileprivate struct Plan {
        var groupsToRemove = [Group]()
        var entriesToRemove = [Entry]()
        var historyIDsToRemove = Set<ObjectIdentifier>()
        var attachmentIDsToRemove = Set<ObjectIdentifier>()
        var iconUUIDsToRemove = Set<UUID>()
        var modifiedEntries = [Entry]()
        var modifiedGroups = [Group]()

        var groupReasons: [ObjectIdentifier: Category] = [:]
        var entryReasons: [ObjectIdentifier: Category] = [:]
        var historyReasons: [ObjectIdentifier: Category] = [:]
        var attachmentReasons: [ObjectIdentifier: Category] = [:]
        var iconReasons: [UUID: Category] = [:]

        var bytesByCategory = [Category: Int]()
        var countsByCategory = [Category: Int]()

        var unusedIcons = [IconItem]()
        var largeIcons = [IconItem]()
        var largeAttachments = [AttachmentItem]()
        var expiredEntries = [ExpiredEntryItem]()
        var shouldDeletePluginData = false

        var totalByteCount: Int {
            return bytesByCategory.values.reduce(0, +)
        }
    }

    private let database: Database
    private let cleanupInventory: CleanupInventory

    public init(database: Database) {
        self.database = database
        self.cleanupInventory = CleanupInventory(for: database)
    }

    public func makeReport(
        options: DatabaseCleanupOptions,
        referenceDate: Date = .now,
        calendar: Calendar = .current
    ) -> Report {
        assert(options.historyAgeMonths >= 0, "historyAgeMonths must be non-negative")
        assert(options.expiredAgeMonths >= 0, "expiredAgeMonths must be non-negative")
        assert(options.iconSizeThreshold >= 0, "iconSizeThreshold must be non-negative")
        assert(options.attachmentSizeThreshold > 0, "attachmentSizeThreshold must be positive")

        var standaloneEstimates = [Estimate]()
        var previewPlans = [Category: Plan]()
        for category in Category.allCases {
            var standaloneOptions = options
            standaloneOptions.disableAllCategories()
            standaloneOptions.setEnabled(true, for: category)
            let plan = makePlan(
                options: standaloneOptions,
                cleanupInventory: cleanupInventory,
                referenceDate: referenceDate,
                calendar: calendar
            )
            previewPlans[category] = plan
            standaloneEstimates.append(Estimate(
                category: category,
                itemCount: plan.countsByCategory[category, default: 0],
                reclaimedByteCount: plan.bytesByCategory[category, default: 0]
            ))
        }

        let selectedPlan = makePlan(
            options: options,
            cleanupInventory: cleanupInventory,
            referenceDate: referenceDate,
            calendar: calendar
        )
        let selectedEstimates = Category.allCases.compactMap { category -> Estimate? in
            guard options.isEnabled(category) else { return nil }
            let standaloneCount = standaloneEstimates
                .first(where: { $0.category == category })?
                .itemCount ?? 0
            return Estimate(
                category: category,
                itemCount: max(
                    selectedPlan.countsByCategory[category, default: 0],
                    standaloneCount
                ),
                reclaimedByteCount: selectedPlan.bytesByCategory[category, default: 0]
            )
        }

        return Report(
            standaloneEstimates: standaloneEstimates,
            selectedEstimates: selectedEstimates,
            selectedByteCount: selectedPlan.totalByteCount,
            unusedIcons: previewPlans[.unusedCustomIcons]!.unusedIcons,
            largeIcons: previewPlans[.largeCustomIcons]!.largeIcons,
            largeAttachments: previewPlans[.largeAttachments]!.largeAttachments,
            expiredEntries: previewPlans[.expiredEntries]!.expiredEntries,
            plan: selectedPlan
        )
    }

    public func apply(_ report: Report) {
        let plan = report.plan

        plan.groupsToRemove.forEach { group in
            guard group.parent != nil else { assertionFailure(); return }
            let reason = plan.groupReasons[group.instanceID].map(String.init(describing:)) ?? "unknown"
            Diag.debug("Removing group \(group.uuid), reason: \(reason)")
            database.delete(group: group, permanently: true)
        }
        plan.entriesToRemove.forEach { entry in
            guard entry.parent != nil else { assertionFailure(); return }
            let reason = plan.entryReasons[entry.instanceID].map(String.init(describing:)) ?? "unknown"
            Diag.debug("Removing entry \(entry.uuid), reason: \(reason)")
            database.delete(entry: entry, permanently: true)
        }

        database.root?.applyToAllChildren(
            groupHandler: nil,
            entryHandler: { entry in
                self.cleanupAttachmentsAndHistory(in: entry, plan: plan)
            }
        )

        if let database2 = database as? Database2 {
            plan.iconUUIDsToRemove.forEach { uuid in
                let reason = plan.iconReasons[uuid].map(String.init(describing:)) ?? "unknown"
                Diag.debug("Removing custom icon \(uuid), reason: \(reason)")
                database2.deleteCustomIcon(uuid: uuid)
            }
            if plan.shouldDeletePluginData {
                Diag.debug("Erasing plugin data, reason: pluginData")
                database2.eraseCustomData()
            }
        }

        var touchedEntryIDs = Set<ObjectIdentifier>()
        plan.modifiedEntries.forEach { entry in
            guard touchedEntryIDs.insert(entry.instanceID).inserted else { return }
            entry.touch(.modified, updateParents: false)
        }
        var touchedGroupIDs = Set<ObjectIdentifier>()
        plan.modifiedGroups.forEach { group in
            guard touchedGroupIDs.insert(group.instanceID).inserted else { return }
            group.touch(.modified, updateParents: false)
        }

        if !plan.modifiedGroups.isEmpty || !plan.modifiedEntries.isEmpty {
            database.root?.touch(.modified, updateParents: false)
        }
    }

    private func cleanupAttachmentsAndHistory(in entry: Entry, plan: Plan) {
        entry.attachments.removeAll(where: { attachment in
            guard plan.attachmentIDsToRemove.contains(attachment.instanceID) else { return false }
            let reason = plan.attachmentReasons[attachment.instanceID].map(String.init(describing:)) ?? "unknown"
            Diag.debug("Removing attachment \"\(attachment.name)\" from entry \(entry.uuid), reason: \(reason)")
            return true
        })
        guard let entry2 = entry as? Entry2 else { return }
        entry2.history.removeAll(where: { historyEntry in
            guard plan.historyIDsToRemove.contains(historyEntry.instanceID) else { return false }
            let reason = plan.historyReasons[historyEntry.instanceID].map(String.init(describing:)) ?? "unknown"
            Diag.debug("Removing history entry \(historyEntry.uuid) from \(entry2.uuid), reason: \(reason)")
            return true
        })
        entry2.history.forEach {
            cleanupAttachmentsAndHistory(in: $0, plan: plan)
        }
    }
}

private struct CleanupInventory {

    struct GroupRecord {
        let group: Group
        let byteCount: Int
    }

    struct EntryRecord {
        let entry: Entry
        let byteCount: Int
    }

    struct HistoryRecord {
        let entry: Entry
        let owner: Entry
        let byteCount: Int
    }

    struct AttachmentRecord {
        let attachment: Attachment
        let entry: Entry
        let owner: Entry
        let isHistory: Bool
        let key: AttachmentDedupKey?
        let byteCount: Int
    }

    struct CustomIconRecord {
        let icon: CustomIcon2
        let byteCount: Int
    }

    struct PluginDataSnapshot {
        let byteCount: Int
        let itemCount: Int
    }

    let recycleBin: Group?
    let groups: [GroupRecord]
    let entries: [EntryRecord]
    let history: [HistoryRecord]
    let attachments: [AttachmentRecord]
    let attachment2GroupedByKey: [AttachmentDedupKey: [AttachmentRecord]]
    let customIcons: [CustomIconRecord]
    let pluginData: PluginDataSnapshot?

    init(for database: Database) {
        let recycleBin = database.getBackupGroup(createIfMissing: false)
        var groups = [GroupRecord]()
        var entries = [EntryRecord]()
        var history = [HistoryRecord]()
        var attachments = [AttachmentRecord]()

        func visitAttachments(of entry: Entry, owner: Entry, isHistory: Bool) {
            entry.attachments.forEach { attachment in
                attachments.append(AttachmentRecord(
                    attachment: attachment,
                    entry: entry,
                    owner: owner,
                    isHistory: isHistory,
                    key: AttachmentDedupKey.make(for: attachment),
                    byteCount: attachment.estimatedByteCount
                ))
            }
        }

        func visitEntry(_ entry: Entry, owner: Entry, isHistory: Bool) {
            if isHistory {
                history.append(HistoryRecord(
                    entry: entry,
                    owner: owner,
                    byteCount: entry.estimatedByteCount
                ))
            } else {
                entries.append(EntryRecord(
                    entry: entry,
                    byteCount: entry.estimatedByteCount
                ))

            }
            visitAttachments(of: entry, owner: owner, isHistory: isHistory)
            guard let entry2 = entry as? Entry2 else { return }
            if isHistory {
                assert(entry2.history.isEmpty, "History entry should not have any history")
            } else {
                entry2.history.forEach {
                    visitEntry($0, owner: entry, isHistory: true)
                }
            }
        }

        func visitGroup(_ group: Group) {
            groups.append(GroupRecord(
                group: group,
                byteCount: group.estimatedByteCount
            ))
            group.entries.forEach { entry in
                visitEntry(entry, owner: entry, isHistory: false)
            }
            group.groups.forEach { subgroup in
                visitGroup(subgroup)
            }
        }

        if let root = database.root {
            visitGroup(root)
        }

        var attachment2GroupedByKey = [AttachmentDedupKey: [AttachmentRecord]]()
        for attRecord in attachments {
            guard let key = attRecord.key else { continue }
            attachment2GroupedByKey[key, default: []].append(attRecord)
        }

        let database2 = database as? Database2
        let customIcons: [CustomIconRecord]? = database2?.customIcons.map {
            CustomIconRecord(icon: $0, byteCount: $0.data.count)
        }
        let pluginData: PluginDataSnapshot? = database2.map {
            PluginDataSnapshot(
                byteCount: $0.meta.customData.estimatedByteCount,
                itemCount: $0.meta.customData.count
            )
        }

        self.recycleBin = recycleBin
        self.groups = groups
        self.entries = entries
        self.history = history
        self.attachments = attachments
        self.attachment2GroupedByKey = attachment2GroupedByKey
        self.customIcons = customIcons ?? []
        self.pluginData = pluginData
    }
}

extension DatabaseCleanupService {
    private func makePlan(
        options: DatabaseCleanupOptions,
        cleanupInventory: CleanupInventory,
        referenceDate: Date,
        calendar: Calendar
    ) -> Plan {
        var builder = PlanBuilder(
            inventory: cleanupInventory,
            options: options,
            referenceDate: referenceDate,
            calendar: calendar
        )

        builder.planRecycleBinRemovals()
        builder.planHistoryRemovals()
        builder.planExpiredEntryRemovals()
        builder.planAttachmentRemovals()

        builder.creditMarkedGroups()
        builder.creditMarkedEntries()
        builder.creditMarkedHistory()
        builder.creditAttachmentPayloads()

        builder.planCustomIconRemovals()
        builder.touchItemsReferencingRemovedIcons()

        builder.planPluginDataRemoval()

        builder.plan.groupReasons = builder.groupRemovalReasons.storage
        builder.plan.entryReasons = builder.entryRemovalReasons.storage
        builder.plan.historyReasons = builder.historyRemovalReasons.storage
        builder.plan.attachmentReasons = builder.attachmentRemovalReasons.storage

        return builder.plan
    }
}

private struct PlanBuilder {
    let inventory: CleanupInventory
    let options: DatabaseCleanupOptions
    let expiredCutoff: Date
    let historyCutoff: Date

    var plan = DatabaseCleanupService.Plan()
    var groupRemovalReasons = RemovalReasons<Group>()
    var entryRemovalReasons = RemovalReasons<Entry>()
    var historyRemovalReasons = RemovalReasons<Entry>()
    var attachmentRemovalReasons = RemovalReasons<Attachment>()

    init(
        inventory: CleanupInventory,
        options: DatabaseCleanupOptions,
        referenceDate: Date,
        calendar: Calendar
    ) {
        self.inventory = inventory
        self.options = options
        self.expiredCutoff = Self.safePast(
            referenceDate,
            lessMonths: options.expiredAgeMonths,
            calendar: calendar
        )
        self.historyCutoff = Self.safePast(
            referenceDate,
            lessMonths: options.historyAgeMonths,
            calendar: calendar
        )
    }

    private static func safePast(
        _ referenceDate: Date,
        lessMonths monthsAgo: Int,
        calendar: Calendar
    ) -> Date {
        guard let cutoff = calendar.date(byAdding: .month, value: -monthsAgo, to: referenceDate) else {
            Diag.warning("Failed to compute cleanup cutoff date, falling back to distantPast")
            return .distantPast
        }
        return cutoff
    }

    mutating func credit(_ byteCount: Int, count: Int, to category: DatabaseCleanupService.Category) {
        plan.bytesByCategory[category, default: 0] += byteCount
        plan.countsByCategory[category, default: 0] += count
    }
}

extension PlanBuilder {
    typealias Category = DatabaseCleanupService.Category
    typealias IconItem = DatabaseCleanupService.IconItem
    typealias AttachmentItem = DatabaseCleanupService.AttachmentItem
    typealias ExpiredEntryItem = DatabaseCleanupService.ExpiredEntryItem

    mutating func planRecycleBinRemovals() {
        guard options.emptyRecycleBin,
              let recycleBin = inventory.recycleBin
        else { return }
        plan.groupsToRemove = recycleBin.groups
        plan.entriesToRemove = recycleBin.entries
        inventory.groups
            .filter {
                $0.group.isDeleted
                && $0.group !== recycleBin
                && groupRemovalReasons[$0.group] == nil
            }
            .forEach {
                groupRemovalReasons[$0.group] = .recycleBin
            }
        inventory.entries
            .filter {
                $0.entry.isDeleted
                && entryRemovalReasons[$0.entry] == nil
            }
            .forEach {
                entryRemovalReasons[$0.entry] = .recycleBin
            }
    }

    mutating func planHistoryRemovals() {
        inventory.history.forEach { record in
            if let ownerEntryReason = entryRemovalReasons[record.owner] {
                historyRemovalReasons[record.entry] = ownerEntryReason
                return
            }

            if options.deleteEntryHistory,
               record.entry.lastModificationTime <= historyCutoff,
               historyRemovalReasons[record.entry] == nil
            {
                historyRemovalReasons[record.entry] = .entryHistory
                plan.historyIDsToRemove.insert(record.entry.instanceID)
                plan.modifiedEntries.append(record.owner)
            }
        }
    }

    mutating func planExpiredEntryRemovals() {
        guard options.deleteExpiredEntries else { return }
        inventory.entries
            .filter {
                $0.entry.canExpire && $0.entry.expiryTime <= expiredCutoff
            }
            .forEach { record in
                plan.expiredEntries.append(ExpiredEntryItem(
                    entry: record.entry,
                    expiryTime: record.entry.expiryTime,
                    byteCount: record.byteCount
                ))
            }

        inventory.entries
            .filter {
                entryRemovalReasons[$0.entry] == nil
                && $0.entry.canExpire
                && $0.entry.expiryTime <= expiredCutoff
            }
            .forEach { record in
                entryRemovalReasons[record.entry] = .expiredEntries
                plan.entriesToRemove.append(record.entry)
            }
    }

    mutating func planAttachmentRemovals() {
        let threshold = options.attachmentSizeThreshold
        inventory.attachments
            .filter {
                $0.attachment.size >= threshold
            }
            .forEach { record in
                plan.largeAttachments.append(AttachmentItem(
                    entry: record.owner,
                    name: record.attachment.name,
                    byteCount: record.byteCount
                ))
            }

        inventory.attachments
            .filter {
                attachmentRemovalReasons[$0.attachment] == nil
            }
            .forEach {
                if let reason = entryRemovalReasons[$0.owner] {
                    attachmentRemovalReasons[$0.attachment] = reason
                } else if let reason = historyRemovalReasons[$0.entry] {
                    attachmentRemovalReasons[$0.attachment] = reason
                }
            }

        inventory.attachments
            .filter {
                attachmentRemovalReasons[$0.attachment] == nil
                && options.deleteHistoryAttachments
                && $0.isHistory
            }
            .forEach { record in
                attachmentRemovalReasons[record.attachment] = .historyAttachments
                plan.attachmentIDsToRemove.insert(record.attachment.instanceID)
                plan.modifiedEntries.append(record.owner)
                plan.countsByCategory[.historyAttachments, default: 0] += 1
            }

        inventory.attachments
            .filter {
                attachmentRemovalReasons[$0.attachment] == nil
                && options.deleteLargeAttachments
                && $0.attachment.size >= threshold
            }
            .forEach { record in
                attachmentRemovalReasons[record.attachment] = .largeAttachments
                plan.attachmentIDsToRemove.insert(record.attachment.instanceID)
                plan.modifiedEntries.append(record.owner)
                plan.countsByCategory[.largeAttachments, default: 0] += 1
            }
    }

    mutating func creditMarkedGroups() {
        guard options.emptyRecycleBin else { return }
        inventory.groups.forEach { record in
            guard let reason = groupRemovalReasons[record.group] else { return }
            credit(record.byteCount, count: 1, to: reason)
        }
    }

    mutating func creditMarkedEntries() {
        inventory.entries.forEach { record in
            guard let reason = entryRemovalReasons[record.entry] else { return }
            credit(record.byteCount, count: 1, to: reason)
        }
    }

    mutating func creditMarkedHistory() {
        inventory.history.forEach { record in
            guard let reason = historyRemovalReasons[record.entry] else { return }
            let count = reason == .entryHistory ? 1 : 0
            credit(record.byteCount, count: count, to: reason)
        }
    }

    mutating func creditAttachmentPayloads() {
        inventory.attachments.forEach { record in
            guard record.key == nil,
                  let reason = attachmentRemovalReasons[record.attachment]
            else { return }
            assert(record.attachment is Attachment1)
            credit(record.byteCount, count: 0, to: reason)
        }

        inventory.attachment2GroupedByKey.values.forEach { references in
            assert(references.allSatisfy { $0.attachment is Attachment2 })
            let removalReasons = references.compactMap { attachmentRemovalReasons[$0.attachment] }
            guard removalReasons.count == references.count,
                  let mainReason = removalReasons.min(by: { $0.rawValue < $1.rawValue })
            else { return }
            credit(references.first?.byteCount ?? 0, count: 0, to: mainReason)
        }
    }

    mutating func planCustomIconRemovals() {
        let inUse = customIconReferencedBySurvivingItems()
        inventory.customIcons.forEach { record in
            let iconItem = IconItem(icon: record.icon, byteCount: record.byteCount)
            let isUnused = !inUse.contains(record.icon.uuid)
            let isLarge = record.icon.data.count >= options.iconSizeThreshold
            if isUnused {
                plan.unusedIcons.append(iconItem)
            }
            if isLarge {
                plan.largeIcons.append(iconItem)
            }
            if options.deleteUnusedCustomIcons && isUnused {
                plan.iconUUIDsToRemove.insert(record.icon.uuid)
                plan.iconReasons[record.icon.uuid] = .unusedCustomIcons
                credit(iconItem.byteCount, count: 1, to: .unusedCustomIcons)
            } else if options.deleteLargeCustomIcons && isLarge {
                plan.iconUUIDsToRemove.insert(record.icon.uuid)
                plan.iconReasons[record.icon.uuid] = .largeCustomIcons
                credit(iconItem.byteCount, count: 1, to: .largeCustomIcons)
            }
        }
    }

    func customIconReferencedBySurvivingItems() -> Set<UUID> {
        var result = Set<UUID>()
        inventory.groups.forEach { groupRecord in
            if !groupRemovalReasons.contains(groupRecord.group),
               let group2 = groupRecord.group as? Group2
            {
                result.insert(group2.customIconUUID)
            }
        }
        inventory.entries.forEach { entryRecord in
            if !entryRemovalReasons.contains(entryRecord.entry),
               let entry2 = entryRecord.entry as? Entry2
            {
                result.insert(entry2.customIconUUID)
            }
        }
        inventory.history.forEach { historyEntryRecord in
            if !historyRemovalReasons.contains(historyEntryRecord.entry),
               let historyEntry2 = historyEntryRecord.entry as? Entry2
            {
                result.insert(historyEntry2.customIconUUID)
            }
        }
        result.remove(UUID.ZERO)
        return result
    }

    mutating func touchItemsReferencingRemovedIcons() {
        guard !plan.iconUUIDsToRemove.isEmpty else { return }
        inventory.groups.forEach { groupRecord in
            if let group2 = groupRecord.group as? Group2,
               plan.iconUUIDsToRemove.contains(group2.customIconUUID)
            {
                plan.modifiedGroups.append(group2)
            }
        }
        inventory.entries.forEach { entryRecord in
            if let entry2 = entryRecord.entry as? Entry2,
               plan.iconUUIDsToRemove.contains(entry2.customIconUUID)
            {
                plan.modifiedEntries.append(entry2)
            }
        }
        inventory.history.forEach { historyEntryRecord in
            if let historyEntry2 = historyEntryRecord.entry as? Entry2,
               plan.iconUUIDsToRemove.contains(historyEntry2.customIconUUID)
            {
                plan.modifiedEntries.append(historyEntryRecord.owner)
            }
        }
    }

    mutating func planPluginDataRemoval() {
        guard options.deletePluginData,
              let pluginData = inventory.pluginData
        else { return }
        plan.shouldDeletePluginData = true
        credit(pluginData.byteCount, count: pluginData.itemCount, to: .pluginData)
    }
}

fileprivate struct RemovalReasons<Item> {
    private(set) var storage: [ObjectIdentifier: DatabaseCleanupService.Category] = [:]

    subscript(_ item: Item) -> DatabaseCleanupService.Category? {
        get { storage[ObjectIdentifier(item as AnyObject)] }
        set { storage[ObjectIdentifier(item as AnyObject)] = newValue }
    }

    func contains(_ item: Item) -> Bool {
        return storage[ObjectIdentifier(item as AnyObject)] != nil
    }
}

extension DatabaseItem {
    var instanceID: ObjectIdentifier {
        return ObjectIdentifier(self)
    }
}

extension Attachment {
    var instanceID: ObjectIdentifier {
        return ObjectIdentifier(self)
    }
}
