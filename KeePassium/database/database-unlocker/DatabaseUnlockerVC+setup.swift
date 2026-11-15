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
    internal func _registerCells() {
        _databaseInfoCellRegistration = DatabaseInfoCell.makeRegistration()
        _progressCellRegistration = ProgressCell.makeRegistration()
        _successCellRegistration = UnlockSuccessCell.makeRegistration()
    }

    internal func _dequeueListCell(
        for item: Item,
        at indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell {
        let cell: UICollectionViewCell
        switch item {
        case .databaseInfo(let config):
            cell = collectionView.dequeueConfiguredReusableCell(
                using: _databaseInfoCellRegistration,
                for: indexPath,
                item: config)
        case .keyForm(let keyItem):
            cell = _dequeueKeyFormCell(for: keyItem, at: indexPath, in: collectionView)
        case .storedMasterKey(let config):
            cell = collectionView.dequeueConfiguredReusableCell(
                using: _basicCellRegistration,
                for: indexPath,
                item: config)
        case .progress:
            cell = collectionView.dequeueConfiguredReusableCell(
                using: _progressCellRegistration,
                for: indexPath,
                item: _makeProgressCellConfig())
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
        case .successConfirmation:
            cell = collectionView.dequeueConfiguredReusableCell(
                using: _successCellRegistration,
                for: indexPath,
                item: _makeSuccessCellConfig())
        }
        cell.focusGroupIdentifier = item.focusGroupIdentifier
        return cell
    }
}
