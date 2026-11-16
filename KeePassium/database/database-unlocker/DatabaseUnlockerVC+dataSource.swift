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
    internal func _applyListSnapshot(animated: Bool) {
        guard isViewLoaded,
              let databaseRef
        else { return }

        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()

        snapshot.appendSection(.databaseInfo)
        snapshot.appendItems([_makeDatabaseInfoItem(for: databaseRef)])

        snapshot.appendSection(.content)
        snapshot.appendItems(makeContentItems())

        if let _errorState {
            snapshot.appendSection(.error)
            snapshot.appendItems([.keyForm(.error(_errorState))])
        }

        let actionItems = makeActionItems()
        if actionItems.count > 0 {
            snapshot.appendSection(.actions)
            snapshot.appendItems(actionItems)
        }

        for item in [Item.primaryActionButton, Item.keyForm(.progress)] {
            if snapshot.itemIdentifiers.contains(item) {
                snapshot.reconfigureItems([item])
            }
        }

        _dataSource.apply(snapshot, animatingDifferences: animated && !UIAccessibility.isReduceMotionEnabled)
    }

    private func makeContentItems() -> [Item] {
        if let progressItems = _makeProgressItems() {
            return progressItems
        }

        if delegate?.canUnlockAutomatically(self) ?? false {
            return [makeRememberedKeyItem()]
        }

        let passwordItems = _makePasswordItems(returnKeyType: .go, isEnabled: !_presentationMode.isInProgress)
        return passwordItems + _makeKeyComponentItems()
    }

    private func makeActionItems() -> [Item] {
        let canUseFallback: Bool
        switch _presentationMode {
        case .idle:
            return [Item.primaryActionButton]
        case .compact(isDone: false),
             .full(isDone: false):
            canUseFallback = _isProgressCancellable
                && _progressPresentation.progress?.isCancelled == false
        case .compact(isDone: true),
             .full(isDone: true):
            canUseFallback = false
        }

        var result = [Item.primaryActionButton]
        if allowsFallback {
            result.append(makeFallbackButtonItem(isEnabled: canUseFallback))
        }
        return result
    }
}

extension DatabaseUnlockerVC {
    private func makeRememberedKeyItem() -> Item {
        let clearButton = UICellAccessory.clearMasterKeyButton { [weak self] in
            guard let self else { return }
            if _presentationMode.isInProgress {
                _cancelProgress()
            } else {
                delegate?.didPressLock(in: self)
                refresh()
                maybeFocusOnPassword()
            }
        }
        let config = BasicCell.Config(
            title: LString.rememberedKeyTitle,
            subtitle: LString.rememberedKeyDescription,
            fixedAccessories: [clearButton],
            handler: { [weak self] in self?._performUnlockIfPossible() }
        )
        return .storedMasterKey(config)
    }

    private func makeFallbackButtonItem(isEnabled: Bool) -> Item {
        return .useFallbackButton(ButtonCell.Config(
            title: LString.actionUseFallbackDatabase,
            style: .plain,
            isEnabled: isEnabled,
            handler: { [weak self] in
                guard let self,
                      allowsFallback,
                      let progress = _progressPresentation.progress,
                      _isProgressCancellable,
                      !progress.isCancelled
                else { return }
                delegate?.didPressUseFallback(in: self)
            }
        ))
    }

    internal func _refreshPrimaryActionButton() {
        guard isViewLoaded else { return }
        var snapshot = _dataSource.snapshot()
        if snapshot.itemIdentifiers.contains(.primaryActionButton) {
            snapshot.reconfigureItems([.primaryActionButton])
            _dataSource.apply(snapshot, animatingDifferences: false)
        }
    }
}

extension DatabaseUnlockerVC {
    internal func _makePrimaryButtonConfig() -> ButtonCell.Config {
        switch _presentationMode {
        case .idle:
            return ButtonCell.Config(
                title: LString.actionUnlockDatabase,
                style: .prominentGlass,
                isEnabled: hasEnoughKeyComponents,
                handler: { [weak self] in self?._performUnlockIfPossible() }
            )
        case .compact, .full:
            return _makeProgressButtonConfig()
        }
    }

    private var hasEnoughKeyComponents: Bool {
        (delegate?.canUnlockAutomatically(self) ?? false) || _hasEnoughKeyComponents
    }
}
