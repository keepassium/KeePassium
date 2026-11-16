//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

extension DatabaseUnlockerVC {
    internal func _dequeueListCell(
        for item: Item,
        at indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell {
        let cell: UICollectionViewCell
        switch item {
        case .keyForm(let keyItem):
            cell = _dequeueKeyFormCell(for: keyItem, at: indexPath, in: collectionView)
        case .storedMasterKey(let config):
            cell = collectionView.dequeueConfiguredReusableCell(
                using: _basicCellRegistration,
                for: indexPath,
                item: config)
        case .primaryActionButton:
            cell = collectionView.dequeueConfiguredReusableCell(
                using: _buttonCellRegistration,
                for: indexPath,
                item: _makePrimaryButtonConfig())
        case .useFallbackButton(let config):
            cell = collectionView.dequeueConfiguredReusableCell(
                using: _buttonCellRegistration,
                for: indexPath,
                item: config)
        }
        cell.focusGroupIdentifier = item.focusGroupIdentifier
        return cell
    }
}
