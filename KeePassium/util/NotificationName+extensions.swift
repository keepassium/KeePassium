//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import Foundation

extension Notification.Name {
    static let macScreenIsLockedNotificationName = Self(rawValue: "com.apple.screenIsLocked")

    static let macScreenIsUnlockedNotificationName = Self(rawValue: "com.apple.screenIsUnlocked")

    static let nsWindowDidBecomeKeyNotificationName = Self(rawValue: "NSWindowDidBecomeKeyNotification")

    static let nsWindowDidResignKeyNotificationName = Self(rawValue: "NSWindowDidResignKeyNotification")

    static let nsApplicationDidBecomeActiveNotificationName =
        Self(rawValue: "NSApplicationDidBecomeActiveNotification")

    static let nsApplicationDidResignActiveNotificationName =
        Self(rawValue: "NSApplicationDidResignActiveNotification")
}
