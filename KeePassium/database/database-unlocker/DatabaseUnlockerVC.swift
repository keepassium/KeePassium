//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

final class DatabaseUnlockerVC: DatabaseKeyInputVC<DatabaseUnlockerVC.Section, DatabaseUnlockerVC.Item> {
    protocol Delegate: AnyObject {
        func shouldDismissFromKeyboard(_ viewController: DatabaseUnlockerVC) -> Bool

        func didPressSelectKeyFile(in viewController: DatabaseUnlockerVC)
        func didPressSelectHardwareKey(in viewController: DatabaseUnlockerVC)

        func canUnlockAutomatically(_ viewController: DatabaseUnlockerVC) -> Bool
        func didPressUnlock(in viewController: DatabaseUnlockerVC)
        func didPressLock(in viewController: DatabaseUnlockerVC)

        func didPressShowDiagnostics(
            at popoverAnchor: PopoverAnchor,
            in viewController: DatabaseUnlockerVC)

        func didPressCancel(in viewController: DatabaseUnlockerVC)
        func didPressUseFallback(in viewController: DatabaseUnlockerVC)
    }

    enum Section: Hashable, ListSection {
        case databaseInfo
        case content // key components / ready to unlock / progress / "Done"
        case error
        case actions // Unlock|Unlocking|Cancel / "Use Local Copy"

        var header: String? { nil }
        var footer: String? { nil }

        var topInset: CGFloat {
            switch self {
            case .databaseInfo, .content:
                return 0
            case .error, .actions:
                return 8
            }
        }

        var bottomInset: CGFloat {
            switch self {
            case .actions:
                return 16
            default:
                return 0
            }
        }
    }

    enum Item: DatabaseKeyFormListItem {
        case keyForm(DatabaseKeyFormItem)
        case storedMasterKey(BasicCell.Config)
        case primaryActionButton
        case useFallbackButton(ButtonCell.Config)

        var focusGroupIdentifier: String { String(describing: self) }
    }

    weak var delegate: Delegate?

    var databaseRef: URLReference! {
        didSet {
            guard isViewLoaded else { return }
            hideErrorMessage(animated: false)
            refresh()
        }
    }

    var allowsFallback = false {
        didSet {
            if _presentationMode.isInProgress {
                refresh()
            }
        }
    }

    private var shouldAutofocus = false

    override var canDismissFromKeyboard: Bool {
        delegate?.shouldDismissFromKeyboard(self) ?? false
    }

    override init() {
        super.init()
        view.backgroundColor = .systemGroupedBackground
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        clearPasswordField()
        refresh()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        navigationController?.setToolbarHidden(true, animated: true)
        if shouldAutofocus {
            maybeFocusOnPassword()
        }
    }

    override func _dequeueCell(
        for item: Item,
        at indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell? {
        _dequeueListCell(for: item, at: indexPath, in: collectionView)
    }

    override func _applySnapshot(animated: Bool) {
        _applyListSnapshot(animated: animated)
    }

    override func _didChangePassword() {
        hideErrorMessage(animated: true)
        _refreshPrimaryActionButton()
    }

    override func _didPressReturnInPassword() {
        _performUnlockIfPossible()
    }

    override func _didPressSelectKeyFile() {
        delegate?.didPressSelectKeyFile(in: self)
    }

    override func _didPressSelectHardwareKey() {
        delegate?.didPressSelectHardwareKey(in: self)
    }

    override var _progressContentSection: Section { .content }
    override var _progressStatusText: String { LString.statusUnlockingDatabase }
    override var _progressDefaultTitle: String { LString.databaseStatusLoading }
    override var _successSymbol: SymbolName { .checkmarkCircle }
    override var _successTitle: String { LString.statusDatabaseReady }

    override func _didPressCancel(progress: ProgressEx) {
        delegate?.didPressCancel(in: self)
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        shouldHighlightItemAt indexPath: IndexPath
    ) -> Bool {
        true
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        canFocusItemAt indexPath: IndexPath
    ) -> Bool {
        switch _dataSource.itemIdentifier(for: indexPath) {
        case .keyForm(let keyItem):
            return keyItem.isFocusable
        case .primaryActionButton,
             .useFallbackButton:
            return true
        default:
            return false
        }
    }

    override func refresh() {
        _applySnapshot(animated: true)
    }

    func clearPasswordField() {
        _passwordText = ""

        guard isViewLoaded else { return }
        var snapshot = _dataSource.snapshot()
        for case .keyForm(.password(let config)) in snapshot.itemIdentifiers {
            config.text = _passwordText
            snapshot.reconfigureItems([.keyForm(.password(config))])
            _dataSource.apply(snapshot, animatingDifferences: false)
        }
    }

    func maybeFocusOnPassword() {
        guard isViewLoaded else {
            shouldAutofocus = true
            return
        }
        shouldAutofocus = false

        if UIAccessibility.isVoiceOverRunning && _errorState != nil {
            return
        }

        if _presentationMode.isInProgress || (delegate?.canUnlockAutomatically(self) ?? false) {
            return
        }

        _focusTextField(inputID: Self._passwordInputID)
    }

    func showMasterKeyInvalid(message: String) {
        showErrorMessage(
            message,
            haptics: .wrongPassword,
            action: .init(title: LString.forgotPasswordQuestion, isLink: true) { [weak self] in
                guard let self else { return }
                URLOpener(self).open(url: URL.AppHelp.invalidDatabasePassword) { [weak self] didOpen in
                    guard let self else { return }
                    if !didOpen {
                        Watchdog.shared.restart()
                        delegate?.didPressShowDiagnostics(at: _collectionView.asPopoverAnchor, in: self)
                    }
                }
            }
        )
        _collectionView.shake()
        maybeFocusOnPassword()
    }
}
