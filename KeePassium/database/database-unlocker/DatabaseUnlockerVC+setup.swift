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
    internal func _makeListLayout() -> UICollectionViewLayout {
        let configuration = UICollectionViewCompositionalLayoutConfiguration()
        configuration.interSectionSpacing = 8
        return UICollectionViewCompositionalLayout(
            sectionProvider: { [weak self] sectionIndex, environment in
                var list = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
                list.headerMode = .none
                list.footerMode = .none
                list.backgroundColor = .clear
                let section = NSCollectionLayoutSection.list(using: list, layoutEnvironment: environment)
                section.contentInsetsReference = .safeArea
                let contentWidth = min(400, max(0, environment.container.effectiveContentSize.width - 32))
                let sideInset = max(16, (environment.container.effectiveContentSize.width - contentWidth) / 2)
                let sectionID = self?._dataSource.sectionIdentifier(for: sectionIndex)
                section.contentInsets = .init(
                    top: sectionID?.topInset ?? 0,
                    leading: sideInset,
                    bottom: sectionID?.bottomInset ?? 0,
                    trailing: sideInset
                )
                return section
            },
            configuration: configuration
        )
    }

    internal func _registerCells() {
        _databaseInfoCellRegistration = DatabaseInfoCell.makeRegistration()
        _passwordCellRegistration = ProtectedTextFieldCollectionCell.makeRegistration()
        _progressCellRegistration = ProgressCell.makeRegistration()
        _successCellRegistration = UnlockSuccessCell.makeRegistration()
        _errorMessageCellRegistration = ErrorMessageCell.makeRegistration()
        _advancedOptionsCellRegistration = AdvancedOptionsCell.makeAdvancedRegistration()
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
        case .keyFile(let config),
             .hardwareKey(let config),
             .storedMasterKey(let config):
            cell = collectionView.dequeueConfiguredReusableCell(
                using: _basicCellRegistration,
                for: indexPath,
                item: config)
        case .password(let config):
            cell = collectionView.dequeueConfiguredReusableCell(
                using: _passwordCellRegistration,
                for: indexPath,
                item: config)
        case .progress:
            cell = collectionView.dequeueConfiguredReusableCell(
                using: _progressCellRegistration,
                for: indexPath,
                item: _makeProgressCellConfig())
        case .error(let config):
            cell = collectionView.dequeueConfiguredReusableCell(
                using: _errorMessageCellRegistration,
                for: indexPath,
                item: config)
        case .advancedOptions(let config):
            cell = collectionView.dequeueConfiguredReusableCell(
                using: _advancedOptionsCellRegistration,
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
