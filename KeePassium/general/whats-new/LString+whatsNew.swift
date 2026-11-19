//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib

extension LString {
    enum WhatsNew {
        static let fullTitle = NSLocalizedString(
            "[WhatsNew/fullTitle]",
            bundle: Bundle.main,
            value: "What's New in KeePassium",
            comment: "Full title for release highlights"
        )
        static let announcementMessage = NSLocalizedString(
            "[WhatsNew/Announcement/body]",
            bundle: Bundle.main,
            value: "Discover new features and improvements in KeePassium.",
            comment: "Call to action in What's New announcement"
        )
        static let titleWhatsNew = NSLocalizedString(
            "[WhatsNew/Announcement/button]",
            bundle: Bundle.main,
            value: "What's New",
            comment: "Button which opens the What's New screen."
        )
        static let titleFullChangelog = NSLocalizedString(
            "[WhatsNew/FullChangelog/title]",
            bundle: Bundle.main,
            value: "Detailed Changelog",
            comment: "Title of the detailed history of app changes over time."
        )
    }
}
