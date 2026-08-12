//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import Foundation

protocol DatabaseCleanupPreset: CaseIterable, RawRepresentable where RawValue == Int {
    var title: String { get }
}

extension DatabaseCleanupVC {
    enum Presets {
        enum HistoryAge: Int, DatabaseCleanupPreset {
            case oneMonth = 1
            case threeMonths = 3
            case sixMonths = 6
            case oneYear = 12

            var title: String { DatabaseCleanupFormatter.duration(months: rawValue) }
        }

        enum IconSizeThreshold: Int, DatabaseCleanupPreset {
            case oneKB = 1_000
            case fiveKB = 5_000
            case tenKB = 10_000
            case fiftyKB = 50_000
            case hundredKB = 100_000

            var title: String { DatabaseCleanupFormatter.overSizeLimit(byteCount: rawValue) }
        }

        enum AttachmentSizeThreshold: Int, DatabaseCleanupPreset {
            case fiftyKB = 50_000
            case hundredKB = 100_000
            case fiveHundredKB = 500_000
            case oneMB = 1_000_000
            case fiveMB = 5_000_000

            var title: String { DatabaseCleanupFormatter.overSizeLimit(byteCount: rawValue) }
        }

        enum ExpiredAge: Int, DatabaseCleanupPreset {
            case oneMonth = 1
            case sixMonths = 6
            case oneYear = 12

            var title: String { DatabaseCleanupFormatter.duration(months: rawValue) }
        }
    }
}
