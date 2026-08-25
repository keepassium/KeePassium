//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
// 
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import StoreKit
import UIKit

extension Product {
    var localizedTrialDuration: String? {
        guard let period = subscription?.introductoryOffer?.period else { return nil }

        var dateComponents = DateComponents()
        let timeFormatter = DateComponentsFormatter()
        switch period.unit {
        case .day:
            dateComponents.setValue(period.value, for: .day)
            timeFormatter.allowedUnits = [.day]
        case .week:
            dateComponents.setValue(7 * period.value, for: .day)
            timeFormatter.allowedUnits = [.day]
        case .month:
            dateComponents.setValue(period.value, for: .month)
            timeFormatter.allowedUnits = [.month]
        case .year:
            dateComponents.setValue(period.value, for: .year)
            timeFormatter.allowedUnits = [.year]
        @unknown default:
            assertionFailure()
            return nil
        }

        timeFormatter.unitsStyle = .full
        timeFormatter.maximumUnitCount = 1
        timeFormatter.formattingContext = .beginningOfSentence
        timeFormatter.zeroFormattingBehavior = .dropAll
        return timeFormatter.string(from: dateComponents)
    }
}
