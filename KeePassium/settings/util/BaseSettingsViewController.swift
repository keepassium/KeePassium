//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import UIKit

class BaseSettingsViewController<Section: ListSection>: BaseListViewController<Section, SettingsItem> {
    private var _textScaleCellRegistration:
        UICollectionView.CellRegistration<TextScaleCell, TextScaleCell.Config>!

    override func _setupDataSource() {
        _textScaleCellRegistration = TextScaleCell.makeRegistration()
        super._setupDataSource()
    }

    override func _dequeueCell(
        for item: SettingsItem,
        at indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell? {
        switch item {
        case .basic(let config):
            return collectionView.dequeueConfiguredReusableCell(
                using: _basicCellRegistration,
                for: indexPath,
                item: config
            )
        case .toggle(let config):
            return collectionView.dequeueConfiguredReusableCell(
                using: _toggleCellRegistration,
                for: indexPath,
                item: config
            )
        case .button(let config):
            return collectionView.dequeueConfiguredReusableCell(
                using: _buttonCellRegistration,
                for: indexPath,
                item: config
            )
        case .picker(let config):
            return collectionView.dequeueConfiguredReusableCell(
                using: _pickerCellRegistration,
                for: indexPath,
                item: config
            )
        case .textScale(let config):
            return collectionView.dequeueConfiguredReusableCell(
                using: _textScaleCellRegistration,
                for: indexPath,
                item: config
            )
        }
    }
}
