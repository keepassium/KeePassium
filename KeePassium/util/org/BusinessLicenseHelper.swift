//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib

enum BusinessLicenseHelper {
    static func maybeMakeExpiredLicenseAnnouncement() -> AnnouncementItem? {
        let title: String

        switch LicenseManager.shared.businessLicenseStatus {
        case .missing, .valid:
            return nil
        case .invalid:
            title = LString.Intune.orgLicenseInvalid
        case .expired:
            title = LString.Intune.orgLicenseExpired
        }
        return AnnouncementItem(
            id: "orgLicenseProblem",
            title: title,
            body: LString.Intune.hintContactYourAdmin,
            image: .symbol(.orgLicenseProblem)?
                .withTintColor(.systemRed, renderingMode: .alwaysOriginal),
            onDidPressClose: nil
        )
    }
}
