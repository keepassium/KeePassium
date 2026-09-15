//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation

public class Group: DatabaseItem, Eraseable {
    public static let defaultIconID = IconID.folder
    public static let defaultOpenIconID = IconID.folderOpen

    public weak var database: Database?
    public var iconID: IconID
    public var name: String
    public var notes: String
    public internal(set) var creationTime: Date
    public internal(set) var lastModificationTime: Date
    public internal(set) var lastAccessTime: Date
    public var expiryTime: Date
    public var canExpire: Bool
    public var isExpired: Bool {
        return canExpire && Date() > expiryTime
    }
    public var isDeleted: Bool

    public var isIncludeChildrenInSearch: Bool {
        return true
    }

    private var isChildrenModified: Bool
    public var groups = [Group]()
    public var entries = [Entry]()

    public var isRoot: Bool { return database?.root === self }

    public var isSmartGroup: Bool {
        return entries.isEmpty && groups.isEmpty && !notes.isEmpty
    }

    override public var estimatedByteCount: Int {
        var size = super.estimatedByteCount
        size += MemoryLayout.size(ofValue: iconID)
        size += name.utf8.count
        size += notes.utf8.count
        size += MemoryLayout.size(ofValue: creationTime)
        size += MemoryLayout.size(ofValue: lastModificationTime)
        size += MemoryLayout.size(ofValue: lastAccessTime)
        size += MemoryLayout.size(ofValue: expiryTime)
        size += MemoryLayout<Bool>.size
        size += MemoryLayout<Bool>.size
        return size
    }

    public var smartGroupQuery: String {
        guard let query = notes.split(maxSplits: 1, whereSeparator: \.isNewline).first else {
            return ""
        }
        return query.trimmingCharacters(in: .whitespaces)
    }

    public func isNameReserved(name: String) -> Bool {
        return false
    }

    init(database: Database?) {
        self.database = database

        iconID = Group.defaultIconID
        name = ""
        notes = ""
        isChildrenModified = true
        canExpire = false
        isDeleted = false
        groups = []
        entries = []

        let now = Date()
        creationTime = now
        lastModificationTime = now
        lastAccessTime = now
        expiryTime = now

        super.init(uuid: UUID.ZERO)
    }
    deinit {
        erase()
    }
    public func erase() {
        entries.removeAll()
        groups.removeAll()

        uuid = UUID.ZERO
        iconID = Group.defaultIconID
        name.erase()
        notes.erase()
        isChildrenModified = true
        canExpire = false
        isDeleted = false

        parent = nil

        let now = Date()
        creationTime = now
        lastModificationTime = now
        lastAccessTime = now
        expiryTime = now
    }

    public func clone(makeNewUUID: Bool) -> Group {
        fatalError("Pure virtual method")
    }

    public func deepClone(makeNewUUIDs: Bool) -> Group {
        let selfCopy = clone(makeNewUUID: makeNewUUIDs)
        groups.forEach {
            let subgroupDeepCopy = $0.deepClone(makeNewUUIDs: makeNewUUIDs)
            selfCopy.add(group: subgroupDeepCopy)
        }
        entries.forEach {
            let entryClone = $0.clone(makeNewUUID: makeNewUUIDs)
            selfCopy.add(entry: entryClone)
        }
        return selfCopy
    }

    public func apply(to target: Group, makeNewUUID: Bool) {
        if makeNewUUID {
            target.uuid = UUID()
        } else {
            target.uuid = uuid
        }
        target.iconID = iconID
        target.name = name
        target.notes = notes
        target.canExpire = canExpire
        target.isDeleted = isDeleted

        target.creationTime = creationTime
        target.lastModificationTime = lastModificationTime
        target.lastAccessTime = lastAccessTime
        target.expiryTime = expiryTime
    }

    public func add(group: Group) {
        assert(group !== self)
        group.parent = self
        groups.append(group)
        group.deepSetDeleted(self.isDeleted)
        isChildrenModified = true
    }

    public func deepSetDeleted(_ isDeleted: Bool) {
        self.isDeleted = isDeleted
        groups.forEach { $0.deepSetDeleted(isDeleted) }
        entries.forEach { $0.isDeleted = isDeleted }
    }

    public func remove(group: Group) {
        guard group.parent === self else {
            return
        }
        groups.remove(group)
        group.parent = nil
        isChildrenModified = true
    }

    public func add(entry: Entry) {
        entry.parent = self
        entry.isDeleted = self.isDeleted
        entries.append(entry)
        isChildrenModified = true
    }

    public func remove(entry: Entry) {
        guard entry.parent === self else {
            return
        }
        entries.remove(entry)
        entry.parent = nil
        isChildrenModified = true
    }

    override public func move(to newGroup: Group) {
        guard newGroup.isAllowedDestination(for: self) else { assertionFailure(); return }
        parent?.remove(group: self)
        newGroup.add(group: self)
    }

    public func isAllowedDestination(for item: DatabaseItem) -> Bool {
        guard item.runtimeUUID != self.runtimeUUID else { return false }
        guard !item.isAncestor(of: self) else { return false }
        return true
    }

    public func findGroup(byUUID uuid: UUID) -> Group? {
        if self.uuid == uuid {
            return self
        }
        for group in groups {
            if let result = group.findGroup(byUUID: uuid) {
                return result
            }
        }
        return nil
    }

    public func findEntry(byUUID uuid: UUID) -> Entry? {
        for group in groups {
            if let result = group.findEntry(byUUID: uuid) {
                return result
            }
        }
        return entries.first(where: { $0.uuid == uuid })
    }

    public func createEntry(creationDate: Date = Date(), detached: Bool = false, uuid: UUID? = nil) -> Entry {
        fatalError("Pure virtual method")
    }

    public func createGroup(detached: Bool = false) -> Group {
        fatalError("Pure virtual method")
    }

    override public func touch(_ mode: DatabaseItem.TouchMode, updateParents: Bool = true) {
        lastAccessTime = Date.now
        switch mode {
        case .accessed:
            break
        case .modified:
            lastModificationTime = Date.now
        case let .modifiedAt(date):
            lastModificationTime = date
        }

        if updateParents {
            parent?.touch(mode, updateParents: true)
        }
    }

    public func collectAllChildren(groups: inout [Group], entries: inout [Entry]) {
        for group in self.groups {
            groups.append(group)
            group.collectAllChildren(groups: &groups, entries: &entries)
        }
        entries.append(contentsOf: self.entries)
    }

    public func applyToAllChildren(
        includeSelf: Bool = false,
        groupHandler: ((Group) -> Void)?,
        entryHandler: ((Entry) -> Void)?
    ) {
        if includeSelf {
            groupHandler?(self)
        }
        entries.forEach { entryHandler?($0) }
        groups.forEach {
            $0.applyToAllChildren(
                includeSelf: true,
                groupHandler: groupHandler,
                entryHandler: entryHandler
            )
        }
    }

    public func collectAllEntries(to entries: inout [Entry]) {
        for group in self.groups {
            group.collectAllEntries(to: &entries)
        }
        entries.append(contentsOf: self.entries)
    }

    public func filter(query: SearchQuery, foundEntries: inout [Entry], foundGroups: inout [Group]) {
        guard !isDeleted else {
            return
        }

        guard isIncludeChildrenInSearch else {
            groups.forEach { subgroup in
                subgroup.filter(query: query, foundEntries: &foundEntries, foundGroups: &foundGroups)
            }
            return
        }

        if query.flattenGroups {
            if !isRoot && matches(query: query, scope: .tags) {
                findAllEntries(deep: true, to: &foundEntries)
                return
            } else if !isRoot && matches(query: query, scope: .fields) {
                findAllEntries(deep: false, to: &foundEntries)
                groups.forEach { subgroup in
                    subgroup.filter(query: query, foundEntries: &foundEntries, foundGroups: &foundGroups)
                }
                return
            } else {
            }
        } else {
            if matches(query: query, scope: .any),
               !isRoot
            {
                foundGroups.append(self)
            }
        }

        entries.forEach { entry in
            if entry.matches(query: query, scope: .any) {
                foundEntries.append(entry)
            }
        }
        groups.forEach { subgroup in
            subgroup.filter(query: query, foundEntries: &foundEntries, foundGroups: &foundGroups)
        }
    }

    private func findAllEntries(deep: Bool, to foundEntries: inout [Entry]) {
        guard !isDeleted else {
            return
        }

        if isIncludeChildrenInSearch {
            foundEntries.append(contentsOf: entries)
        }

        if deep {
            groups.forEach { subgroup in
                subgroup.findAllEntries(deep: deep, to: &foundEntries)
            }
        }
    }
}

extension Array where Element == Group {
    mutating func remove(_ group: Group) {
        if let index = firstIndex(where: { $0 === group }) {
            remove(at: index)
        }
    }
}
