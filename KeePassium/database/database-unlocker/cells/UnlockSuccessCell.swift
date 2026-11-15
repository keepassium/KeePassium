//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

final class UnlockSuccessCell: BasicCell {
    final class Config: ListItemConfig {
        let minimumHeight: CGFloat

        init(minimumHeight: CGFloat) {
            self.minimumHeight = minimumHeight
            super.init(
                title: LString.Progress.done,
                image: .symbol(.lockOpen, tint: .iconTint),
                isEnabled: true
            )
        }

        override func isEqual(_ another: ListItemConfig?) -> Bool {
            guard let another = another as? Config else { return false }
            return super.isEqual(another)
                && minimumHeight == another.minimumHeight
        }

        override func hash(into hasher: inout Hasher) {
            super.hash(into: &hasher)
            hasher.combine(minimumHeight)
        }
    }

    private var minimumHeight: CGFloat = 0

    static func makeRegistration() -> UICollectionView.CellRegistration<UnlockSuccessCell, Config> {
        .init { cell, _, config in
            cell.configure(with: config)
        }
    }

    private func configure(with itemConfig: Config) {
        minimumHeight = itemConfig.minimumHeight
        super.configure(with: BasicCell.Config(
            title: itemConfig.title,
            image: itemConfig.image,
            handler: nil
        ))
    }

    override func preferredLayoutAttributesFitting(
        _ layoutAttributes: UICollectionViewLayoutAttributes
    ) -> UICollectionViewLayoutAttributes {
        let attributes = super.preferredLayoutAttributesFitting(layoutAttributes)
        attributes.size.height = max(attributes.size.height, minimumHeight)
        return attributes
    }
}
