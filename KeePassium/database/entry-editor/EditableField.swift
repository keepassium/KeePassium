//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
// 
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation
import KeePassiumLib

class EditableFieldFactory {
    public static func makeAll(from entry: Entry, in database: Database) -> [EditableField] {
        let viewableFields = ViewableEntryFieldFactory.makeAll(
            from: entry,
            in: database,
            excluding: [.nonEditable]
        )
        return viewableFields
            .filter { $0.field != nil }
            .map { EditableField(field: $0.field!) }
    }
}

class EditableField: BasicViewableField {
    override var internalName: String {
        get { return field?.name ?? "" }
        set {
            if let field { field.name = newValue }
        }
    }

    var nameForEditor: String {
        guard let field else { return "" }
        if field.name == EntryField.otp {
            return field.name
        }
        return field.nameForViewer
    }

    override var value: String? {
        get { return field?.value }
        set {
            if let field { field.value = newValue ?? "" }
        }
    }

    override var isProtected: Bool {
        get { return field?.isProtected ?? false }
        set {
            if let field { field.isProtected = newValue }
        }
    }

    public var textContentType: UITextContentType? {
        switch internalName {
        case EntryField.userName:
            return .username
        case EntryField.password:
            if Settings.current.acceptAutoFillInput {
                return .password
            } else {
                return nil
            }
        case EntryField.url:
            return .URL
        default:
            if let _ = EntryField.getExtraURLIndex(from: internalName) {
                return .URL
            }
            return nil
        }
    }

    var isValid: Bool

    init(field: EntryField) {
        isValid = true
        super.init(fieldOrNil: field, isValueHidden: field.isProtected)
    }
}
