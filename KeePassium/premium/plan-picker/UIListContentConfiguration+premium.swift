//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import UIKit

extension UIListContentConfiguration {
    static func premiumFeatureRow(
        symbolName: SymbolName,
        title: String,
        description: String?
    ) -> UIListContentConfiguration {
        return premiumRow(symbolName: symbolName, title: title, description: description)
    }

    static func premiumInfoStepRow(
        symbolName: SymbolName,
        title: String,
        description: String?
    ) -> UIListContentConfiguration {
        return premiumRow(symbolName: symbolName, title: title, description: description)
    }

    private static func premiumRow(
        symbolName: SymbolName,
        title: String,
        description: String?
    ) -> UIListContentConfiguration {
        var content = UIListContentConfiguration.subtitleCell()
        content.text = title
        content.textProperties.font = .preferredFont(forTextStyle: .headline)
        content.secondaryText = description
        content.secondaryTextProperties.font = .preferredFont(forTextStyle: .subheadline)
        content.secondaryTextProperties.color = .secondaryLabel
        content.textToSecondaryTextVerticalPadding = 4

        content.image = .symbol(symbolName)
        content.imageProperties.tintColor = .tintColor
        content.imageProperties.preferredSymbolConfiguration = .init(pointSize: 32, weight: .light)
        content.imageProperties.reservedLayoutSize.width = 32
        content.imageToTextPadding = 24

        content.directionalLayoutMargins.leading = 0
        content.directionalLayoutMargins.trailing = 0
        content.directionalLayoutMargins.top = 8
        content.directionalLayoutMargins.bottom = 8
        return content
    }
}
