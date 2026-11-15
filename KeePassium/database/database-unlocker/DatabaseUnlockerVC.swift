//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

final class DatabaseUnlockerVC: BaseListViewController<DatabaseUnlockerVC.Section, DatabaseUnlockerVC.Item> {
    protocol Delegate: AnyObject {
        func shouldDismissFromKeyboard(_ viewController: DatabaseUnlockerVC) -> Bool

        func didPressSelectKeyFile(
            at popoverAnchor: PopoverAnchor,
            in viewController: DatabaseUnlockerVC)
        func didPressSelectHardwareKey(
            at popoverAnchor: PopoverAnchor,
            in viewController: DatabaseUnlockerVC)
        func shouldDismissPopovers(in viewController: DatabaseUnlockerVC)

        func canUnlockAutomatically(_ viewController: DatabaseUnlockerVC) -> Bool
        func didPressUnlock(in viewController: DatabaseUnlockerVC)
        func didPressLock(in viewController: DatabaseUnlockerVC)

        func didPressShowDiagnostics(
            at popoverAnchor: PopoverAnchor,
            in viewController: DatabaseUnlockerVC)

        func didPressCancelAction(
            _ action: ProgressOverlay.CancelAction,
            in viewController: DatabaseUnlockerVC)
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

    enum Item: Hashable {
        case databaseInfo(DatabaseInfoCell.Config)
        case password(TextFieldCollectionCell.Config)
        case keyFile(BasicCell.Config)
        case hardwareKey(BasicCell.Config)
        case storedMasterKey(BasicCell.Config)
        case progress
        case successConfirmation
        case error(ErrorMessageCell.Config)
        case advancedOptions(AdvancedOptionsCell.Config)
        case primaryActionButton
        case useFallbackButton(ButtonCell.Config)

        var focusGroupIdentifier: String { String(describing: self) }
    }

    internal struct ProgressPresentation {
        var title: String? { progress?.localizedDescription }
        var minimumHeight: CGFloat = 0
        var progress: ProgressEx?
        var isCancellable: Bool { progress?.isCancellable ?? false }
        var cancelPressCount = 0
    }

    weak var delegate: Delegate?

    var databaseRef: URLReference! {
        didSet {
            guard isViewLoaded else { return }
            hideErrorMessage(animated: false)
            refresh()
        }
    }

    var password: String { _passwordText }
    private(set) var keyFileRef: URLReference?
    private(set) var hardwareKey: HardwareKey?
    var allowsFallback = false {
        didSet {
            if _presentationMode.isUnlocking {
                refresh()
            }
        }
    }

    internal var _presentationMode: DatabaseUnlockerPresentationMode = .idle

    private var shouldAutofocus = false
    internal var _passwordText = ""
    internal static let _passwordInputID = "databasePassword"

    internal var _errorState: ErrorMessageCell.Config?

    internal weak var _keyFileItemConfig: BasicCell.Config?
    internal weak var _hardwareKeyItemConfig: BasicCell.Config?

    internal var _progressPresentation = ProgressPresentation()

    internal var _databaseInfoCellRegistration: UICollectionView
            .CellRegistration<DatabaseInfoCell, DatabaseInfoCell.Config>!
    internal var _passwordCellRegistration: UICollectionView
            .CellRegistration<ProtectedTextFieldCollectionCell, ProtectedTextFieldCollectionCell.Config>!
    internal var _progressCellRegistration: UICollectionView
            .CellRegistration<ProgressCell, ProgressCell.Config>!
    internal var _successCellRegistration: UICollectionView
            .CellRegistration<UnlockSuccessCell, UnlockSuccessCell.Config>!
    internal var _errorMessageCellRegistration: UICollectionView
            .CellRegistration<ErrorMessageCell, ErrorMessageCell.Config>!
    internal var _advancedOptionsCellRegistration: UICollectionView
            .CellRegistration<AdvancedOptionsCell, AdvancedOptionsCell.Config>!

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

    override func _makeCollectionView(layout: UICollectionViewLayout) -> UICollectionView {
        DatabaseUnlockerCollectionView(frame: .zero, collectionViewLayout: layout)
    }

    override func _setupCollectionView() {
        super._setupCollectionView()
        _collectionView.backgroundColor = .clear
        _collectionView.keyboardDismissMode = .interactive
    }

    override func _makeLayout() -> UICollectionViewLayout {
        _makeListLayout()
    }

    override func _setupDataSource() {
        _registerCells()
        super._setupDataSource()
    }

    override func _dequeueCell(
        for item: Item,
        at indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell? {
        _dequeueListCell(for: item, at: indexPath, in: collectionView)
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
        case .password:
            return false
        case .keyFile,
             .hardwareKey,
             .advancedOptions,
             .primaryActionButton,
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
        for case .password(let config) in snapshot.itemIdentifiers {
            config.text = _passwordText
            snapshot.reconfigureItems([.password(config)])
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

        if _presentationMode.isUnlocking || (delegate?.canUnlockAutomatically(self) ?? false) {
            return
        }

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            _collectionView.layoutIfNeeded()
            let inputCells = _collectionView.visibleCells.compactMap({ $0 as? TextFieldCollectionCell })
            if let passwordCell = inputCells.first(where: { $0.inputID == Self._passwordInputID }) {
                passwordCell.focusTextField()
            }
        }
    }

    func setKeyFile(_ fileRef: URLReference?) {
        keyFileRef = fileRef
        guard isViewLoaded else { return }
        hideErrorMessage(animated: false)
        if let errorDetails = fileRef?.error?.localizedDescription {
            let message = String.localizedStringWithFormat(LString.keyFileErrorTemplate, errorDetails)
            Diag.warning(message)
            showErrorMessage(message)
        }
        refresh()

        if fileRef != nil,
           let _keyFileItemConfig,
           _errorState == nil
        {
            _moveAccessibilityFocus(to: .keyFile(_keyFileItemConfig))
        }
    }

    func setHardwareKey(_ hardwareKey: HardwareKey?) {
        self.hardwareKey = hardwareKey
        Diag.info(hardwareKey == nil ? "No hardware key selected" : "Hardware key selected")
        guard isViewLoaded else { return }
        refresh()

        if hardwareKey != nil,
           let _hardwareKeyItemConfig,
           _errorState == nil
        {
            _moveAccessibilityFocus(to: .hardwareKey(_hardwareKeyItemConfig))
        }
    }

    func showErrorMessage(
        _ text: String,
        reason: String? = nil,
        helpURL: URL? = nil,
        haptics: HapticFeedback.Kind? = nil,
        action: ErrorMessageAction? = nil
    ) {
        let fullText = [text, reason].compactMap { $0 }.joined(separator: "\n")
        Diag.error(fullText)
        if let haptics {
            HapticFeedback.play(haptics)
        }

        let resolvedAction: ErrorMessageAction?
        if let action {
            resolvedAction = action
        } else if let helpURL {
            resolvedAction = .init(title: LString.actionViewHelpArticle, isLink: true) { [weak self] in
                guard let self else { return }
                URLOpener(self).open(url: helpURL)
            }
        } else {
            resolvedAction = nil
        }

        let errorState = ErrorMessageCell.Config(message: fullText, action: resolvedAction)
        _errorState = errorState
        StoreReviewSuggester.registerEvent(.trouble)
        refresh()

        let didFocusOnError = _moveAccessibilityFocus(to: .error(errorState))
        if !didFocusOnError {
            UIAccessibility.post(notification: .announcement, argument: fullText)
        }
    }

    func hideErrorMessage(animated: Bool) {
        guard _errorState != nil else { return }
        _errorState = nil
        _applySnapshot(animated: animated)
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
