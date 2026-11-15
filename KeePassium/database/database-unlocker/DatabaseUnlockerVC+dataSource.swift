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
    internal func _applySnapshot(animated: Bool) {
        guard isViewLoaded,
              let databaseRef
        else { return }

        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()

        snapshot.appendSection(.databaseInfo)
        snapshot.appendItems([makeDatabaseInfoItem(databaseRef)])

        snapshot.appendSection(.content)
        snapshot.appendItems(makeContentItems())

        if let _errorState {
            snapshot.appendSection(.error)
            snapshot.appendItems([.error(_errorState)])
        }

        let actionItems = makeActionItems()
        if actionItems.count > 0 {
            snapshot.appendSection(.actions)
            snapshot.appendItems(actionItems)
        }

        for item in [Item.primaryActionButton, Item.progress] {
            if snapshot.itemIdentifiers.contains(item) {
                snapshot.reconfigureItems([item])
            }
        }

        _dataSource.apply(snapshot, animatingDifferences: animated && !UIAccessibility.isReduceMotionEnabled)
    }

    private func makeContentItems() -> [Item] {
        _keyFileItemConfig = nil
        _hardwareKeyItemConfig = nil

        switch _presentationMode {
        case .idle, .compact(isDone: false):
            break
        case .full(isDone: false):
            return [.progress]
        case .compact(isDone: true),
             .full(isDone: true):
            return [.successConfirmation]
        }

        if delegate?.canUnlockAutomatically(self) ?? false {
            return [makeRememberedKeyItem()]
        }

        var items: [Item] = [makePasswordItem()]
        if let keyFileRef {
            items.append(makeKeyFileItem(keyFileRef))
        }
        if let hardwareKey {
            items.append(makeHardwareKeyItem(hardwareKey))
        }
        if keyFileRef == nil || hardwareKey == nil {
            items.append(makeAdvancedOptionsItem())
        }
        return items
    }

    private func makeActionItems() -> [Item] {
        let canUseFallback: Bool
        switch _presentationMode {
        case .idle:
            return [Item.primaryActionButton]
        case .compact(isDone: false),
             .full(isDone: false):
            canUseFallback = _progressPresentation.isCancellable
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
    private func makeDatabaseInfoItem(_ databaseRef: URLReference) -> Item {
        let config = DatabaseInfoCell.Config(
            title: databaseRef.visibleFileName,
            subtitle: databaseRef.fileProvider?.localizedName,
            symbol: databaseRef.getIconSymbol(fileType: .database)
        )
        return .databaseInfo(config)
    }

    private func makePasswordItem() -> Item {
        let config = ProtectedTextFieldCollectionCell.Config(
            title: "",
            text: _passwordText,
            placeholder: LString.fieldPassword,
            accessibilityLabel: LString.fieldPassword,
            isEnabled: !_presentationMode.isUnlocking,
            inputID: Self._passwordInputID,
            returnKeyType: .go,
            textDidChange: { [weak self] text in
                guard let self,
                      _passwordText != text
                else { return }

                _passwordText = text
                hideErrorMessage(animated: true)
                refreshPrimaryActionButton()
            },
            didPressReturn: { [weak self] _ in
                self?._performUnlockIfPossible()
            }
        )
        return .password(config)
    }

    private func makeRememberedKeyItem() -> Item {
        let clearButton = UICellAccessory.clearMasterKeyButton { [weak self] in
            guard let self else { return }
            if _presentationMode.isUnlocking {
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

    private func makeKeyFileItem(_ keyFileRef: URLReference) -> Item {
        let isProtected = Settings.current.isKeyFileInputProtected
        let protectionToggle = UICellAccessory.protectionToggle(
            isOn: isProtected,
            accessibilityLabel: LString.toggleShowKeyFile,
            onToggle: { [weak self] isOn in
                guard let self else { return }
                Settings.current.isKeyFileInputProtected = isOn
                if ManagedAppConfig.shared.isManaged(key: .protectKeyFileInput) {
                    showManagedSettingNotification()
                }
                refresh()
            }
        )
        let title = isProtected ? LString.keyFileSelected : keyFileRef.visibleFileName
        let config = BasicCell.Config(
            title: title,
            fixedAccessories: [protectionToggle],
            handler: { [weak self] in self?._addKeyFile() }
        )
        _keyFileItemConfig = config
        return .keyFile(config)
    }

    private func makeHardwareKeyItem(_ hardwareKey: HardwareKey) -> Item {
        let isProtected = Settings.current.isHardwareKeyInputProtected
        let protectionToggle = UICellAccessory.protectionToggle(
            isOn: isProtected,
            accessibilityLabel: LString.toggleShowHardwareKey,
            onToggle: { [weak self] isOn in
                guard let self else { return }
                Settings.current.isHardwareKeyInputProtected = isOn
                if ManagedAppConfig.shared.isManaged(key: .protectHardwareKeyInput) {
                    showManagedSettingNotification()
                }
                refresh()
            }
        )
        let title = isProtected ? LString.hardwareKeySelected : hardwareKey.localizedDescription
        let config = BasicCell.Config(
            title: title,
            fixedAccessories: [protectionToggle],
            handler: { [weak self] in self?._addHardwareKey() }
        )
        _hardwareKeyItemConfig = config
        return .hardwareKey(config)
    }

    private func makeAdvancedOptionsItem() -> Item {
        let canAddKeyFile = keyFileRef == nil
        let canAddHardwareKey = hardwareKey == nil
        let config = AdvancedOptionsCell.Config(
            title: LString.titleAdvancedUnlockOptions,
            didPressAddKeyFile: canAddKeyFile ? { [weak self] in self?._addKeyFile() } : nil,
            didPressAddHardwareKey: canAddHardwareKey ? { [weak self] in self?._addHardwareKey() } : nil
        )
        return .advancedOptions(config)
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
                      _progressPresentation.isCancellable,
                      !progress.isCancelled
                else { return }
                delegate?.didPressUseFallback(in: self)
            }
        ))
    }

    private func refreshPrimaryActionButton() {
        guard isViewLoaded else { return }
        var snapshot = _dataSource.snapshot()
        if snapshot.itemIdentifiers.contains(.primaryActionButton) {
            snapshot.reconfigureItems([.primaryActionButton])
            _dataSource.apply(snapshot, animatingDifferences: false)
        }
    }
}

extension DatabaseUnlockerVC {
    internal func _makeProgressCellConfig() -> ProgressCell.Config {
        return ProgressCell.Config(
            title: _progressPresentation.title ?? LString.databaseStatusLoading,
            minimumHeight: _progressPresentation.minimumHeight,
            progress: _progressPresentation.progress
        )
    }

    internal func _makeSuccessCellConfig() -> UnlockSuccessCell.Config {
        return UnlockSuccessCell.Config(minimumHeight: _progressPresentation.minimumHeight)
    }

    internal func _makePrimaryButtonConfig() -> ButtonCell.Config {
        switch _presentationMode {
        case .idle:
            return ButtonCell.Config(
                title: LString.actionUnlockDatabase,
                style: .prominentGlass,
                isEnabled: hasEnoughKeyComponents,
                handler: { [weak self] in self?._performUnlockIfPossible() }
            )
        case .compact(let isDone):
            return ButtonCell.Config(
                title: isDone ? LString.Progress.done : LString.statusUnlockingDatabase,
                style: .tinted,
                isEnabled: _progressPresentation.isCancellable && !isDone,
                showsActivityIndicator: !isDone,
                handler: { [weak self] in self?._cancelProgress() }
            )
        case .full(let isDone):
            return ButtonCell.Config(
                title: isDone ? LString.Progress.done : LString.actionCancel,
                style: .tinted,
                isEnabled: _progressPresentation.isCancellable && !isDone,
                handler: { [weak self] in self?._cancelProgress() }
            )
        }
    }

    private var hasEnoughKeyComponents: Bool {
        (delegate?.canUnlockAutomatically(self) ?? false)
            || _passwordText.isNotEmpty
            || keyFileRef != nil
            || hardwareKey != nil
    }
}
