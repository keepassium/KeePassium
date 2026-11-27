//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import UIKit

class BasicCell: UICollectionViewListCell {
    typealias Handler = () -> Void
    private var handler: Handler?

    class func makeRegistration<CellType: BasicCell>()
        -> UICollectionView.CellRegistration<CellType, Config>
    {
        return UICollectionView.CellRegistration<CellType, Config> {
            cell, _, itemConfig in
            cell.configure(with: itemConfig)
        }
    }

    func configure(with itemConfig: Config) {
        self.handler = itemConfig.handler

        var content: UIListContentConfiguration
        if itemConfig.decorators.contains(.value) {
            content = UIListContentConfiguration.valueCell()
        } else {
            content = UIListContentConfiguration.cell()
        }
        if itemConfig.decorators.contains(.protected) {
            content.text = "* * * *"
            content.secondaryText = nil
        } else {
            content.text = itemConfig.title
            content.secondaryText = itemConfig.subtitle
        }
        content.image = itemConfig.image
        if content.image != nil {
            let iconSize = CGSize(width: 30, height: 30)
            content.imageProperties.maximumSize = iconSize
            content.imageProperties.reservedLayoutSize = iconSize
        }

        content.textProperties.font = .preferredFont(forTextStyle: .body)
        if itemConfig.decorators.contains(.secondary) {
            content.textProperties.color = .secondaryLabel
        }
        if itemConfig.decorators.contains(.action) {
            content.textProperties.color = .actionTint
        }
        if itemConfig.decorators.contains(.destructive) {
            content.textProperties.color = .destructiveTint
        }
        content.textProperties.colorTransformer = .init { color in
            return itemConfig.isEnabled ? color : .disabledText
        }
        content.secondaryTextProperties.color = .secondaryLabel
        self.contentConfiguration = content

        var accessories = itemConfig.fixedAccessories
        if itemConfig.needsPremium {
            let badge = PremiumBadgeAccessory()
            let premiumAccessory = UICellAccessory.customView(
                configuration: .init(customView: badge, placement: .trailing())
            )
            accessories.append(premiumAccessory)
        }
        self.accessories = accessories

        isUserInteractionEnabled = itemConfig.isEnabled
        if itemConfig.isEnabled {
            accessibilityTraits.remove(.notEnabled)
        } else {
            accessibilityTraits.insert(.notEnabled)
        }
        if itemConfig.handler != nil {
            accessibilityTraits.insert(.button)
        } else {
            accessibilityTraits.remove(.button)
        }
    }
}

extension BasicCell: InteractiveCell {
    override var keyCommands: [UIKeyCommand]? {[
        UIKeyCommand(input: "\r", modifierFlags: [], action: #selector(didPressPrimaryAction)),
        UIKeyCommand(input: " ", modifierFlags: [], action: #selector(didPressPrimaryAction)),
    ]}

    @objc private func didPressPrimaryAction(_ sender: Any) {
        Watchdog.shared.restart()
        performPrimaryAction()
    }

    func performPrimaryAction() {
        handler?()
    }

    var canBeHighlighted: Bool {
        handler != nil
    }
}

extension BasicCell {
    enum Decorator {
        case action
        case destructive
        case value
        case secondary
        case protected
    }

    final class Config: ListItemConfig {
        var handler: Handler?
        var decorators: Set<Decorator> = []

        var fixedAccessories: [UICellAccessory] = []

        init(
            title: String,
            subtitle: String? = nil,
            image: UIImage? = nil,
            isEnabled: Bool = true,
            decorators: Set<Decorator> = [],
            fixedAccessories: [UICellAccessory] = [],
            handler: Handler?
        ) {
            self.handler = handler
            self.decorators = decorators
            self.fixedAccessories = fixedAccessories
            super.init(title: title, subtitle: subtitle, image: image, isEnabled: isEnabled)
        }

        override func isEqual(_ another: ListItemConfig?) -> Bool {
            guard let another = another as? Self else { return false }
            return super.isEqual(another)
                && self.decorators == another.decorators
        }

        override func hash(into hasher: inout Hasher) {
            super.hash(into: &hasher)
            hasher.combine(decorators)
        }
    }
}
