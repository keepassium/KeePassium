//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

final class DatabaseInfoCell: UICollectionViewListCell {
    private static let imageSize = CGSize(width: 32, height: 32)

    final class Config: ListItemConfig {
        init(title: String, subtitle: String?, symbol: SymbolName?) {
            let image = UIImage.symbol(symbol)?.applyingSymbolConfiguration(
                .init(pointSize: DatabaseInfoCell.imageSize.width)
            )
            super.init(title: title, subtitle: subtitle, image: image, isEnabled: true)
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)

        automaticallyUpdatesBackgroundConfiguration = false
        backgroundConfiguration = .clear()
        contentView.backgroundColor = .clear
        isAccessibilityElement = true
        accessibilityTraits = .staticText
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    static func makeRegistration()
        -> UICollectionView.CellRegistration<DatabaseInfoCell, Config>
    {
        .init { cell, _, config in
            cell.configure(with: config)
        }
    }

    private func configure(with itemConfig: Config) {
        var content = UIListContentConfiguration.subtitleCell()
        content.text = itemConfig.title
        content.textProperties.font = .preferredFont(forTextStyle: .body)
        content.textProperties.numberOfLines = 0
        content.textProperties.lineBreakMode = .byCharWrapping

        content.secondaryText = itemConfig.subtitle
        content.secondaryTextProperties.numberOfLines = 1
        content.secondaryTextProperties.lineBreakMode = .byTruncatingTail
        content.textToSecondaryTextVerticalPadding = 2

        content.image = itemConfig.image
        content.imageProperties.maximumSize = Self.imageSize
        content.imageProperties.reservedLayoutSize = Self.imageSize

        content.directionalLayoutMargins.top = 0
        content.directionalLayoutMargins.bottom = 0
        contentConfiguration = content

        accessibilityLabel = [itemConfig.title, itemConfig.subtitle]
            .compactMap { $0 }
            .joined(separator: ", ")
    }
}
