//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib

extension AutoFillContextSavingMode {
    public var title: String {
        switch self {
        case .inactive:
            return LString.autoFillRememberContextDisabledTitle
        case .hostname:
            return LString.autoFillRememberContextByHostnameTitle
        case .hostnameAndPath:
            return LString.autoFillRememberContextByHostnameAndPathTitle
        }
    }
    public var subtitle: String? {
        switch self {
        case .inactive:
            return nil
        case .hostname:
            return "https://example.com"
        case .hostnameAndPath:
            return "https://example.com/path"
        }
    }
}
