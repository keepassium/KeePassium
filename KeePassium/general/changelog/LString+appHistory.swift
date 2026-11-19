//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib

extension LString {
    static let perpetualLicense = NSLocalizedString(
        "[Premium/perpetualLicense]",
        value: "Perpetual license",
        comment: "Name of the permanent/never-ending license."
    )
    static let premiumFreePlanPrice = NSLocalizedString(
        "[Premium/Price Plan/Free/price]",
        value: "Free",
        comment: "Price of the free pricing plan"
    )
}

extension LString.A11y {
    static let includedInLicense = NSLocalizedString(
        "[Accessibility/AppHistory/includedItem]",
        value: "Included in your license.",
        comment: "Accessibility notification for premium items enabled by user's license."
    )
}
