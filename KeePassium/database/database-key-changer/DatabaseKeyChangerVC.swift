//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

final class DatabaseKeyChangerVC:
    DatabaseKeyInputVC<DatabaseKeyChangerVC.Section, DatabaseKeyChangerVC.Item>
{
    protocol Delegate: AnyObject {
        func didPressSelectKeyFile(in viewController: DatabaseKeyChangerVC)
        func didPressSelectHardwareKey(in viewController: DatabaseKeyChangerVC)
        func didPressSaveChanges(in viewController: DatabaseKeyChangerVC)
    }

    enum Section: Hashable, ListSection {
        case databaseInfo
        case masterKey
        case error
        case actions

        var header: String? { nil }
        var footer: String? { nil }

        var topInset: CGFloat {
            switch self {
            case .databaseInfo, .masterKey:
                return 0
            case .error, .actions:
                return 8
            }
        }

        var bottomInset: CGFloat {
            switch self {
            case .databaseInfo, .masterKey, .error:
                return 0
            case .actions:
                return 16
            }
        }
    }

    private enum WeakPasswordWarningState {
        case none
        case shown
        case accepted
    }

    enum Item: DatabaseKeyFormListItem {
        case keyForm(DatabaseKeyFormItem)
        case saveButton

        var focusGroupIdentifier: String { String(describing: self) }
    }

    weak var delegate: Delegate?

    private let databaseFile: DatabaseFile
    private var shouldAutofocus = true
    private var weakPasswordWarning: WeakPasswordWarningState = .none

    private var isDismissalBlocked = false
    private var wasModalInPresentation = false

    private var canSaveChanges: Bool {
        !_presentationMode.isInProgress && _hasEnoughKeyComponents
    }

    init(databaseFile: DatabaseFile) {
        self.databaseFile = databaseFile
        super.init()
        _showsRepeatPassword = true
        _passwordPlaceholder = LString.fieldNewPassword
        view.backgroundColor = .systemGroupedBackground
        navigationItem.title = LString.titleMasterKey
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if shouldAutofocus {
            shouldAutofocus = false
            maybeFocusOnPassword()
        }
    }

    override func _dequeueCell(
        for item: Item,
        at indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell? {
        let cell: UICollectionViewCell
        switch item {
        case .keyForm(let keyItem):
            cell = _dequeueKeyFormCell(for: keyItem, at: indexPath, in: collectionView)
        case .saveButton:
            cell = collectionView.dequeueConfiguredReusableCell(
                using: _buttonCellRegistration,
                for: indexPath,
                item: makeSaveChangesConfig())
        }
        cell.focusGroupIdentifier = item.focusGroupIdentifier
        return cell
    }

    override func _applySnapshot(animated: Bool) {
        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        snapshot.appendSection(.databaseInfo)
        snapshot.appendItems([_makeDatabaseInfoItem(for: databaseFile)])
        snapshot.appendSection(.masterKey)
        if let progressItems = _makeProgressItems() {
            snapshot.appendItems(progressItems)
        } else {
            let isEnabled = !_presentationMode.isInProgress
            snapshot.appendItems(_makePasswordItems(returnKeyType: .done, isEnabled: isEnabled))
            snapshot.appendItems(_makeKeyComponentItems())
        }
        if let _errorState {
            snapshot.appendSection(.error)
            snapshot.appendItems([.keyForm(.error(_errorState))])
        }
        snapshot.appendSection(.actions)
        snapshot.appendItems([.saveButton])

        snapshot.reconfigureItems([.saveButton])
        if snapshot.itemIdentifiers.contains(.keyForm(.progress)) {
            snapshot.reconfigureItems([.keyForm(.progress)])
        }
        _dataSource.apply(snapshot, animatingDifferences: animated && !UIAccessibility.isReduceMotionEnabled)
    }

    override func _didChangePassword() {
        _updatePasswordQuality()
        refreshButtons()
        weakPasswordWarning = .none
        hideErrorMessage(animated: true)
    }

    override func _didChangeRepeatPassword() {
        hideErrorMessage(animated: true)
    }

    override func _didPressReturnInPassword() {
        didPressSaveChanges()
    }

    override func _didPressSelectKeyFile() {
        guard !_presentationMode.isInProgress else {
            assertionFailure("Cannot select key file while saving")
            return
        }
        view.endEditing(true)
        hideErrorMessage(animated: true)
        delegate?.didPressSelectKeyFile(in: self)
    }

    override func _didPressSelectHardwareKey() {
        guard !_presentationMode.isInProgress else {
            assertionFailure("Cannot select hardware key while saving")
            return
        }
        view.endEditing(true)
        hideErrorMessage(animated: true)
        delegate?.didPressSelectHardwareKey(in: self)
    }

    override var _progressContentSection: Section { .masterKey }
    override var _progressStatusText: String { LString.databaseStatusSaving }
    override var _progressDefaultTitle: String { LString.databaseStatusSaving }
    override var _successSymbol: SymbolName? { .checkmarkCircle }

    override func _didPressCancel(progress: ProgressEx) {
        progress.cancel(reason: .userRequest)
    }

    override func _didChangePresentationMode() {
        preventDialogDismissal(_presentationMode.isInProgress)
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        canFocusItemAt indexPath: IndexPath
    ) -> Bool {
        switch _dataSource.itemIdentifier(for: indexPath) {
        case .keyForm(let keyItem):
            return keyItem.isFocusable
        case .saveButton:
            return true
        case nil:
            return false
        }
    }

    override func refresh() {
        _applySnapshot(animated: true)
    }

    override func hideErrorMessage(animated: Bool) {
        if weakPasswordWarning == .shown {
            weakPasswordWarning = .none
        }
        super.hideErrorMessage(animated: animated)
    }

    func maybeFocusOnPassword() {
        guard !UIAccessibility.isVoiceOverRunning,
              !_presentationMode.isInProgress
        else { return }
        _focusTextField(inputID: Self._passwordInputID)
    }

    private func preventDialogDismissal(_ isBlocked: Bool) {
        guard isBlocked != isDismissalBlocked else { return }
        isDismissalBlocked = isBlocked
        navigationItem.leftBarButtonItem?.isEnabled = !isBlocked
        guard let navigationController else { return }
        if isBlocked {
            wasModalInPresentation = navigationController.isModalInPresentation
            navigationController.isModalInPresentation = true
        } else {
            navigationController.isModalInPresentation = wasModalInPresentation
        }
    }

    private func refreshButtons() {
        var snapshot = _dataSource.snapshot()
        snapshot.reconfigureItems([.saveButton])
        _dataSource.apply(snapshot, animatingDifferences: false)
    }
}

extension DatabaseKeyChangerVC {
    private func makeSaveChangesConfig() -> ButtonCell.Config {
        switch _presentationMode {
        case .idle:
            break
        case .compact, .full:
            return _makeProgressButtonConfig()
        }

        let title = weakPasswordWarning == .shown
            ? LString.actionContinueAnyway
            : LString.actionSaveChanges
        return ButtonCell.Config(
            title: title,
            style: .prominentGlass,
            isEnabled: canSaveChanges,
            handler: { [weak self] in
                self?.didPressSaveChanges()
            }
        )
    }
}

extension DatabaseKeyChangerVC {
    private func verifyEnteredKey(success successHandler: @escaping () -> Void) {
        guard _hasEnoughKeyComponents else {
            Diag.warning("No key components entered, cannot save")
            return
        }

        guard _isPasswordRepeatedCorrectly else {
            showErrorMessage(LString.passwordsDoNotMatch, haptics: .wrongPassword)
            _focusTextField(inputID: Self._repeatPasswordInputID)
            return
        }

        let entropy = Float(_passwordQuality?.entropy ?? 0)
        let length = _passwordText.count
        guard ManagedAppConfig.shared.isAcceptableDatabasePassword(length: length, entropy: entropy) else {
            Diag.warning("Database password strength does not meet organization's requirements")
            showErrorMessage(
                LString.orgRequiresStrongerDatabasePassword,
                image: .symbol(.managedParameter),
                haptics: .wrongPassword
            )
            return
        }

        let isGoodEnough = entropy > PasswordQuality.minDatabasePasswordEntropy
        if isGoodEnough || keyFileRef != nil || hardwareKey != nil || weakPasswordWarning == .accepted {
            successHandler()
            return
        }
        if weakPasswordWarning == .shown {
            weakPasswordWarning = .accepted
            hideErrorMessage(animated: true)
            successHandler()
            return
        }
        weakPasswordWarning = .shown
        showErrorMessage(LString.databasePasswordTooWeak, haptics: .error)
    }

    private func didPressSaveChanges() {
        guard canSaveChanges else { return }
        verifyEnteredKey(success: { [weak self] in
            guard let self else { return }
            view.endEditing(true)
            delegate?.didPressSaveChanges(in: self)
        })
    }
}
