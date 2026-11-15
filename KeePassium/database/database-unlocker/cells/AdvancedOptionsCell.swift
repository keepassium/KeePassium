//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

final class AdvancedOptionsCell: BasicCell {
    final class Config: ListItemConfig {
        let didPressAddKeyFile: (() -> Void)?
        let didPressAddHardwareKey: (() -> Void)?

        init(
            title: String,
            didPressAddKeyFile: (() -> Void)?,
            didPressAddHardwareKey: (() -> Void)?
        ) {
            self.didPressAddKeyFile = didPressAddKeyFile
            self.didPressAddHardwareKey = didPressAddHardwareKey
            super.init(title: title, isEnabled: true)
        }

        override func isEqual(_ another: ListItemConfig?) -> Bool {
            guard let another = another as? Config else { return false }
            return super.isEqual(another)
                && (didPressAddKeyFile != nil) == (another.didPressAddKeyFile != nil)
                && (didPressAddHardwareKey != nil) == (another.didPressAddHardwareKey != nil)
        }

        override func hash(into hasher: inout Hasher) {
            super.hash(into: &hasher)
            hasher.combine(didPressAddKeyFile != nil)
            hasher.combine(didPressAddHardwareKey != nil)
        }
    }

    private let menuButton: UIButton = {
        let menuButton = UIButton(type: .system)
        var buttonConfiguration = UIButton.Configuration.plain()
        buttonConfiguration.image = .symbol(.ellipsisCircle)
        buttonConfiguration.contentInsets = .zero
        buttonConfiguration.preferredSymbolConfigurationForImage = .init(
            textStyle: .body,
            scale: .medium
        )
        menuButton.configuration = buttonConfiguration
        menuButton.showsMenuAsPrimaryAction = true
        menuButton.isAccessibilityElement = false
        menuButton.setContentHuggingPriority(.required, for: .horizontal)
        menuButton.setContentHuggingPriority(.required, for: .vertical)
        menuButton.setContentCompressionResistancePriority(.required, for: .horizontal)
        menuButton.setContentCompressionResistancePriority(.required, for: .vertical)
        menuButton.sizeToFit()
        return menuButton
    }()

    static func makeAdvancedRegistration()
        -> UICollectionView.CellRegistration<AdvancedOptionsCell, Config>
    {
        .init { cell, _, config in
            cell.configure(with: config)
        }
    }

    private func configure(with itemConfig: Config) {
        let keyFileAction = UIAction(
            title: LString.fieldKeyFile,
            image: .symbol(.keyFile),
            attributes: itemConfig.didPressAddKeyFile == nil ? [.disabled] : [],
            handler: { _ in itemConfig.didPressAddKeyFile?() }
        )
        let hardwareKeyAction = UIAction(
            title: LString.fieldHardwareKey,
            image: .symbol(.usbDongle),
            attributes: itemConfig.didPressAddHardwareKey == nil ? [.disabled] : [],
            handler: { _ in itemConfig.didPressAddHardwareKey?() }
        )
        menuButton.menu = UIMenu(children: [keyFileAction, hardwareKeyAction])

        let accessory = UICellAccessory.customView(configuration: .init(
            customView: menuButton,
            placement: .trailing()
        ))
        super.configure(with: BasicCell.Config(
            title: itemConfig.title,
            decorators: [.secondary],
            fixedAccessories: [accessory],
            handler: { [weak self] in
                self?.showMenu()
            }
        ))
    }

    private func showMenu() {
        guard menuButton.window != nil else { return }
        menuButton.performPrimaryAction()
    }
}
