//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

final class DatabaseCreatorVC:
    DatabaseKeyInputVC<DatabaseCreatorVC.Section, DatabaseCreatorVC.Item>,
    BusyStateIndicating
{
    protocol Delegate: AnyObject {
        func didPressSaveDatabase(in databaseCreatorVC: DatabaseCreatorVC)
        func didPressPickKeyFile(
            in databaseCreatorVC: DatabaseCreatorVC,
            at popoverAnchor: PopoverAnchor)
        func didPressPickHardwareKey(
            in databaseCreatorVC: DatabaseCreatorVC,
            at popoverAnchor: PopoverAnchor)
    }

    enum Section: Hashable, ListSection {
        case fileName
        case masterKey
        case error
        case actions

        var header: String? {
            switch self {
            case .fileName:
                return LString.titleDatabaseFileName
            case .masterKey:
                return LString.titleMasterKey
            case .error, .actions:
                return nil
            }
        }
        var footer: String? { nil }

        var topInset: CGFloat {
            switch self {
            case .fileName, .masterKey:
                return 0
            case .error, .actions:
                return 8
            }
        }

        var bottomInset: CGFloat {
            switch self {
            case .fileName, .masterKey, .error:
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
        case fileName
        case keyForm(DatabaseKeyFormItem)
        case saveButton

        var focusGroupIdentifier: String { String(describing: self) }
    }

    weak var delegate: Delegate?

    var databaseFileName: String { fileNameText }

    private var fileNameText = LString.defaultDatabaseFileName
    private var isBusy = false
    private var shouldAutofocus = true
    private var weakPasswordWarning: WeakPasswordWarningState = .none

    private static let fileNameInputID = "databaseFileName"

    private var isFileNameValid: Bool {
        fileNameText.isNotEmpty && !fileNameText.contains("/")
    }
    private var canSaveDatabase: Bool {
        !isBusy && isFileNameValid && _hasEnoughKeyComponents
    }

    private var textFieldCellRegistration: UICollectionView
            .CellRegistration<TextFieldCollectionCell, TextFieldCollectionCell.Config>!

    override init() {
        super.init()
        view.backgroundColor = .systemGroupedBackground
        navigationItem.title = LString.titleNewDatabase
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

    override func _setupDataSource() {
        textFieldCellRegistration = TextFieldCollectionCell.makeRegistration()
        super._setupDataSource()
    }

    override func _dequeueCell(
        for item: Item,
        at indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell? {
        let cell: UICollectionViewCell
        switch item {
        case .fileName:
            cell = collectionView.dequeueConfiguredReusableCell(
                using: textFieldCellRegistration,
                for: indexPath,
                item: makeFileNameConfig())
        case .keyForm(let keyItem):
            cell = _dequeueKeyFormCell(for: keyItem, at: indexPath, in: collectionView)
        case .saveButton:
            cell = collectionView.dequeueConfiguredReusableCell(
                using: _buttonCellRegistration,
                for: indexPath,
                item: makeSaveDatabaseConfig())
        }
        cell.focusGroupIdentifier = item.focusGroupIdentifier
        return cell
    }

    override func _applySnapshot(animated: Bool) {
        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        snapshot.appendSection(.fileName)
        snapshot.appendItems([.fileName])
        snapshot.appendSection(.masterKey)
        snapshot.appendItems([_makePasswordItem(returnKeyType: .continue)])
        snapshot.appendItems(_makeKeyComponentItems())
        if let _errorState {
            snapshot.appendSection(.error)
            snapshot.appendItems([.keyForm(.error(_errorState))])
        }
        snapshot.appendSection(.actions)
        snapshot.appendItems([.saveButton])

        snapshot.reconfigureItems([.saveButton])
        _dataSource.apply(snapshot, animatingDifferences: animated && !UIAccessibility.isReduceMotionEnabled)
    }

    override func _didChangePassword() {
        _updatePasswordQuality()
        refreshButtons()
        weakPasswordWarning = .none
        hideErrorMessage(animated: true)
    }

    override func _didPressReturnInPassword() {
        didPressSaveDatabase()
    }

    override func _didPressSelectKeyFile(at popoverAnchor: PopoverAnchor) {
        view.endEditing(true)
        hideErrorMessage(animated: true)
        delegate?.didPressPickKeyFile(in: self, at: popoverAnchor)
    }

    override func _didPressSelectHardwareKey(at popoverAnchor: PopoverAnchor) {
        view.endEditing(true)
        hideErrorMessage(animated: true)
        delegate?.didPressPickHardwareKey(in: self, at: popoverAnchor)
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        canFocusItemAt indexPath: IndexPath
    ) -> Bool {
        switch _dataSource.itemIdentifier(for: indexPath) {
        case .fileName:
            return false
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

    func indicateState(isBusy: Bool) {
        self.isBusy = isBusy
        refresh()
    }

    override func hideErrorMessage(animated: Bool) {
        if weakPasswordWarning == .shown {
            weakPasswordWarning = .none
        }
        super.hideErrorMessage(animated: animated)
    }

    func maybeFocusOnPassword() {
        guard !UIAccessibility.isVoiceOverRunning else { return }
        _focusTextField(inputID: Self._passwordInputID)
    }

    private func refreshButtons() {
        var snapshot = _dataSource.snapshot()
        snapshot.reconfigureItems([.saveButton])
        _dataSource.apply(snapshot, animatingDifferences: false)
    }
}

extension DatabaseCreatorVC {
    private func makeFileNameConfig() -> TextFieldCollectionCell.Config {
        return TextFieldCollectionCell.Config(
            title: "",
            text: fileNameText,
            placeholder: LString.databaseFileNamePlaceholder,
            accessibilityLabel: LString.titleDatabaseFileName,
            inputID: Self.fileNameInputID,
            nextInputID: Self._passwordInputID,
            textDidChange: { [weak self] text in
                guard let self else { return }
                fileNameText = text
                refreshButtons()
            },
            didPressReturn: { [weak self] nextInputID in
                guard let self, let nextInputID else { return }
                _focusTextField(inputID: nextInputID)
            }
        )
    }

    private func makeSaveDatabaseConfig() -> ButtonCell.Config {
        let title = weakPasswordWarning == .shown
            ? LString.actionContinueAnyway
            : LString.actionContinue
        return ButtonCell.Config(
            title: title,
            style: .prominentGlass,
            isEnabled: canSaveDatabase,
            showsActivityIndicator: isBusy,
            handler: { [weak self] in
                self?.didPressSaveDatabase()
            }
        )
    }
}

extension DatabaseCreatorVC {
    private func verifyEnteredKey(success successHandler: @escaping () -> Void) {
        guard _hasEnoughKeyComponents else {
            showErrorMessage(
                NSLocalizedString(
                    "[Database/Create] Please enter a password or choose a key file.",
                    value: "Please enter a password or choose a key file.",
                    comment: "Hint shown when both password and key file are empty."),
                haptics: .wrongPassword
            )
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

    private func didPressSaveDatabase() {
        guard canSaveDatabase else { return }
        verifyEnteredKey(success: { [weak self] in
            guard let self else { return }
            delegate?.didPressSaveDatabase(in: self)
        })
    }
}
