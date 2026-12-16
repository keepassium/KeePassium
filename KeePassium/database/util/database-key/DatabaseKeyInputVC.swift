//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

enum DatabaseKeyFormItem: Hashable {
    case databaseInfo(DatabaseInfoCell.Config)
    case password(ProtectedTextFieldCollectionCell.Config)
    case repeatPassword(ProtectedTextFieldCollectionCell.Config)
    case keyFile(BasicCell.Config)
    case hardwareKey(BasicCell.Config)
    case advancedOptions(AdvancedOptionsCell.Config)
    case error(ErrorMessageCell.Config)
    case progress

    var isFocusable: Bool {
        switch self {
        case .password, .repeatPassword:
            return false
        case .databaseInfo, .error, .progress:
            return false
        case .keyFile, .hardwareKey, .advancedOptions:
            return true
        }
    }
}

protocol DatabaseKeyFormListItem: Hashable {
    static func keyForm(_ item: DatabaseKeyFormItem) -> Self
}

enum DatabaseKeyInputLayout {
    static let maxContentWidth: CGFloat = 400
}

class DatabaseKeyInputVC<Section: ListSection, Item: DatabaseKeyFormListItem>:
    BaseListViewController<Section, Item>
{
    internal static var _passwordInputID: String { "databasePassword" }
    internal static var _repeatPasswordInputID: String { "databaseRepeatPassword" }

    var password: String { _passwordText }
    private(set) var keyFileRef: URLReference?
    private(set) var hardwareKey: HardwareKey?

    internal var _passwordText = ""
    internal var _repeatPasswordText = ""

    internal var _showsRepeatPassword = false

    private var isPasswordProtected = true

    internal var _passwordPlaceholder = LString.fieldPassword
    internal var _repeatPasswordPlaceholder = LString.fieldRepeatPassword

    internal var _isPasswordRepeatedCorrectly: Bool {
        !_showsRepeatPassword || _passwordText == _repeatPasswordText
    }

    internal private(set) var _passwordQuality: PasswordQuality?

    internal var _errorState: ErrorMessageCell.Config?

    internal var _isErrorMessageShown: Bool { _errorState != nil }

    internal var _hasEnoughKeyComponents: Bool {
        _passwordText.isNotEmpty || keyFileRef != nil || hardwareKey != nil
    }

    internal var _presentationMode: ProgressPresentationMode = .idle

    internal var _progressPresentation = ProgressPresentationState()

    internal var _switchToFullProgressTask: DispatchWorkItem?

    private var keyFileItem: DatabaseKeyFormItem?
    private var hardwareKeyItem: DatabaseKeyFormItem?

    private var databaseInfoCellRegistration: UICollectionView
            .CellRegistration<DatabaseInfoCell, DatabaseInfoCell.Config>!
    private var passwordCellRegistration: UICollectionView
            .CellRegistration<ProtectedTextFieldCollectionCell, ProtectedTextFieldCollectionCell.Config>!
    private var advancedOptionsCellRegistration: UICollectionView
            .CellRegistration<AdvancedOptionsCell, AdvancedOptionsCell.Config>!
    private var errorMessageCellRegistration: UICollectionView
            .CellRegistration<ErrorMessageCell, ErrorMessageCell.Config>!
    private var progressCellRegistration: UICollectionView
            .CellRegistration<ProgressCell, ProgressCell.Config>!

    internal func _applySnapshot(animated: Bool) {
        fatalError("Subclass must override _applySnapshot(animated:)")
    }

    internal func _didChangePassword() {}

    internal func _didChangeRepeatPassword() {}

    internal func _didPressReturnInPassword() {}

    internal func _didPressSelectKeyFile() {
        fatalError("Subclass must override _didPressSelectKeyFile()")
    }

    internal func _didPressSelectHardwareKey() {
        fatalError("Subclass must override _didPressSelectHardwareKey()")
    }

    internal var _progressContentSection: Section {
        fatalError("Subclass must override _progressContentSection")
    }

    internal var _progressStatusText: String {
        fatalError("Subclass must override _progressStatusText")
    }

    internal var _progressDefaultTitle: String {
        fatalError("Subclass must override _progressDefaultTitle")
    }

    internal var _successSymbol: SymbolName? {
        fatalError("Subclass must override _successSymbol")
    }

    internal var _successTitle: String { LString.Progress.done }

    internal func _didChangePresentationMode() {}

    internal func _didPressCancel(progress: ProgressEx) {
        fatalError("Subclass must override _didPressCancel(progress:)")
    }

    override func _makeCollectionView(layout: UICollectionViewLayout) -> UICollectionView {
        DatabaseKeyInputCollectionView(frame: .zero, collectionViewLayout: layout)
    }

    override func _setupCollectionView() {
        super._setupCollectionView()
        view.backgroundColor = .systemBackground
        _collectionView.backgroundColor = .clear
        _collectionView.keyboardDismissMode = .interactive
    }

    override func _makeLayout() -> UICollectionViewLayout {
        let configuration = UICollectionViewCompositionalLayoutConfiguration()
        configuration.interSectionSpacing = 8
        return UICollectionViewCompositionalLayout(
            sectionProvider: { [weak self] sectionIndex, environment in
                let sectionID = self?._dataSource.sectionIdentifier(for: sectionIndex)
                var list = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
                list.headerMode = sectionID?.header == nil ? .none : .supplementary
                list.backgroundColor = .clear
                let section = NSCollectionLayoutSection.list(using: list, layoutEnvironment: environment)
                section.contentInsets.top = sectionID?.topInset ?? 0
                section.contentInsets.bottom = sectionID?.bottomInset ?? 0
                self?.restrictWidth(of: section, in: environment)
                return section
            },
            configuration: configuration
        )
    }

    override func _setupDataSource() {
        databaseInfoCellRegistration = DatabaseInfoCell.makeRegistration()
        passwordCellRegistration = ProtectedTextFieldCollectionCell.makeRegistration()
        advancedOptionsCellRegistration = AdvancedOptionsCell.makeAdvancedRegistration()
        errorMessageCellRegistration = ErrorMessageCell.makeRegistration()
        progressCellRegistration = ProgressCell.makeRegistration()
        super._setupDataSource()
    }

    internal func _dequeueKeyFormCell(
        for keyItem: DatabaseKeyFormItem,
        at indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell {
        switch keyItem {
        case .databaseInfo(let config):
            return collectionView.dequeueConfiguredReusableCell(
                using: databaseInfoCellRegistration,
                for: indexPath,
                item: config)
        case .password(let config):
            let cell = collectionView.dequeueConfiguredReusableCell(
                using: passwordCellRegistration,
                for: indexPath,
                item: config)
            cell.quality = _passwordQuality
            setupFieldProtectionSync(for: cell)
            return cell
        case .repeatPassword(let config):
            let cell = collectionView.dequeueConfiguredReusableCell(
                using: passwordCellRegistration,
                for: indexPath,
                item: config)
            cell.quality = nil
            setupFieldProtectionSync(for: cell)
            return cell
        case .keyFile(let config),
             .hardwareKey(let config):
            return collectionView.dequeueConfiguredReusableCell(
                using: _basicCellRegistration,
                for: indexPath,
                item: config)
        case .advancedOptions(let config):
            return collectionView.dequeueConfiguredReusableCell(
                using: advancedOptionsCellRegistration,
                for: indexPath,
                item: config)
        case .error(let config):
            return collectionView.dequeueConfiguredReusableCell(
                using: errorMessageCellRegistration,
                for: indexPath,
                item: config)
        case .progress:
            return collectionView.dequeueConfiguredReusableCell(
                using: progressCellRegistration,
                for: indexPath,
                item: _makeProgressCellConfig())
        }
    }

    func showErrorMessage(
        _ text: String,
        reason: String? = nil,
        image: UIImage? = nil,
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

        let errorState = ErrorMessageCell.Config(
            message: fullText,
            image: image,
            action: resolvedAction
        )
        _errorState = errorState
        StoreReviewSuggester.registerEvent(.trouble)
        refresh()

        let errorItem = Item.keyForm(.error(errorState))
        _scrollToVisible(errorItem, animated: !UIAccessibility.isVoiceOverRunning)
        let didFocusOnError = _moveAccessibilityFocus(to: errorItem)
        if !didFocusOnError {
            UIAccessibility.post(notification: .announcement, argument: fullText)
        }
    }

    func hideErrorMessage(animated: Bool) {
        guard _errorState != nil else { return }
        _errorState = nil
        _applySnapshot(animated: animated)
    }

    func setKeyFile(_ fileRef: URLReference?) {
        keyFileRef = fileRef
        hideErrorMessage(animated: false)
        refresh()

        if let errorDetails = fileRef?.error?.localizedDescription {
            let message = String.localizedStringWithFormat(LString.keyFileErrorTemplate, errorDetails)
            Diag.warning(message)
            showErrorMessage(message, haptics: .error)
            return
        }
        if fileRef != nil,
           let keyFileItem,
           !_isErrorMessageShown
        {
            _moveAccessibilityFocus(to: .keyForm(keyFileItem))
        }
    }

    func setHardwareKey(_ hardwareKey: HardwareKey?) {
        self.hardwareKey = hardwareKey
        if let hardwareKey {
            Diag.info("Hardware key selected: \(hardwareKey.description)")
        } else {
            Diag.info("No hardware key selected")
        }
        refresh()

        if hardwareKey != nil,
           let hardwareKeyItem,
           !_isErrorMessageShown
        {
            _moveAccessibilityFocus(to: .keyForm(hardwareKeyItem))
        }
    }

    private func restrictWidth(
        of section: NSCollectionLayoutSection,
        in environment: NSCollectionLayoutEnvironment
    ) {
        let availableWidth = environment.container.effectiveContentSize.width
        let contentWidth = min(DatabaseKeyInputLayout.maxContentWidth, max(0, availableWidth - 32))
        let sideInset = max(16, (availableWidth - contentWidth) / 2)
        section.contentInsetsReference = .safeArea
        section.contentInsets.leading = sideInset
        section.contentInsets.trailing = sideInset
    }

    internal func _scrollToVisible(_ item: Item, animated: Bool) {
        _collectionView.layoutIfNeeded()
        guard let indexPath = _dataSource.indexPath(for: item),
              let itemFrame = _collectionView.layoutAttributesForItem(at: indexPath)?.frame
        else {
            return
        }
        _collectionView.scrollRectToVisible(itemFrame, animated: animated)
    }

    internal func _focusTextField(inputID: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            _collectionView.layoutIfNeeded()
            let inputCells = _collectionView.visibleCells.compactMap { $0 as? TextFieldCollectionCell }
            inputCells.first(where: { $0.inputID == inputID })?.focusTextField()
        }
    }

    internal func _updatePasswordQuality() {
        let text = _passwordText
        setPasswordQuality(nil)
        PasswordQuality.estimate(for: text) { [weak self] quality in
            guard let self,
                  _passwordText == text
            else { return }
            setPasswordQuality(quality)
        }
    }

    private func setupFieldProtectionSync(for cell: ProtectedTextFieldCollectionCell) {
        cell.isProtected = isPasswordProtected
        cell.protectionDidChange = { [weak self] isProtected in
            self?.setPasswordProtection(isProtected)
        }
    }

    private func setPasswordProtection(_ isProtected: Bool) {
        guard isProtected != isPasswordProtected else {
            return
        }
        isPasswordProtected = isProtected
        let passwordInputIDs = [Self._passwordInputID, Self._repeatPasswordInputID]
        _collectionView.visibleCells.forEach { cell in
            if let protectedFieldCell = cell as? ProtectedTextFieldCollectionCell,
               let inputID = protectedFieldCell.inputID,
               passwordInputIDs.contains(inputID)
            {
                protectedFieldCell.isProtected = isProtected
            }
        }
    }

    private func setPasswordQuality(_ quality: PasswordQuality?) {
        _passwordQuality = quality
        let passwordCell = _collectionView.visibleCells
            .compactMap { $0 as? ProtectedTextFieldCollectionCell }
            .first(where: { $0.inputID == Self._passwordInputID })
        passwordCell?.quality = quality
    }
}

extension DatabaseKeyInputVC {
    internal func _makeDatabaseInfoItem(for databaseRef: URLReference) -> Item {
        let config = DatabaseInfoCell.Config(
            title: databaseRef.visibleFileName,
            subtitle: databaseRef.fileProvider?.localizedName,
            symbol: databaseRef.getIconSymbol(fileType: .database)
        )
        return .keyForm(.databaseInfo(config))
    }

    internal func _makeDatabaseInfoItem(for databaseFile: DatabaseFile) -> Item {
        let config = DatabaseInfoCell.Config(
            title: databaseFile.visibleFileName,
            subtitle: databaseFile.fileProvider?.localizedName,
            symbol: databaseFile.getIconSymbol()
        )
        return .keyForm(.databaseInfo(config))
    }

    internal func _makePasswordItems(
        returnKeyType: UIReturnKeyType,
        isEnabled: Bool = true
    ) -> [Item] {
        guard _showsRepeatPassword else {
            return [makePasswordItem(returnKeyType: returnKeyType, isEnabled: isEnabled, nextInputID: nil)]
        }
        let passwordItem = makePasswordItem(
            returnKeyType: .next,
            isEnabled: isEnabled,
            nextInputID: Self._repeatPasswordInputID
        )
        let repeatPasswordItem = makeRepeatPasswordItem(returnKeyType: returnKeyType, isEnabled: isEnabled)
        return [passwordItem, repeatPasswordItem]
    }

    private func makePasswordItem(
        returnKeyType: UIReturnKeyType,
        isEnabled: Bool,
        nextInputID: String?
    ) -> Item {
        let config = ProtectedTextFieldCollectionCell.Config(
            title: "",
            text: _passwordText,
            placeholder: _passwordPlaceholder,
            accessibilityLabel: _passwordPlaceholder,
            isEnabled: isEnabled,
            inputID: Self._passwordInputID,
            nextInputID: nextInputID,
            returnKeyType: returnKeyType,
            textDidChange: { [weak self] text in
                guard let self,
                      _passwordText != text
                else { return }
                _passwordText = text
                _didChangePassword()
            },
            didPressReturn: { [weak self] nextInputID in
                guard let self else { return }
                if let nextInputID {
                    _focusTextField(inputID: nextInputID)
                } else {
                    _didPressReturnInPassword()
                }
            }
        )
        return .keyForm(.password(config))
    }

    private func makeRepeatPasswordItem(returnKeyType: UIReturnKeyType, isEnabled: Bool) -> Item {
        let config = ProtectedTextFieldCollectionCell.Config(
            title: "",
            text: _repeatPasswordText,
            placeholder: _repeatPasswordPlaceholder,
            accessibilityLabel: _repeatPasswordPlaceholder,
            isEnabled: isEnabled,
            inputID: Self._repeatPasswordInputID,
            returnKeyType: returnKeyType,
            textDidChange: { [weak self] text in
                guard let self,
                      _repeatPasswordText != text
                else { return }
                _repeatPasswordText = text
                _didChangeRepeatPassword()
            },
            didPressReturn: { [weak self] _ in
                self?._didPressReturnInPassword()
            }
        )
        return .keyForm(.repeatPassword(config))
    }

    internal func _makeKeyComponentItems() -> [Item] {
        keyFileItem = nil
        hardwareKeyItem = nil

        var items = [DatabaseKeyFormItem]()
        if let keyFileRef {
            let item = makeKeyFileItem(keyFileRef)
            keyFileItem = item
            items.append(item)
        }
        if let hardwareKey {
            let item = makeHardwareKeyItem(hardwareKey)
            hardwareKeyItem = item
            items.append(item)
        }
        if keyFileRef == nil || hardwareKey == nil {
            items.append(makeAdvancedOptionsItem())
        }
        return items.map { .keyForm($0) }
    }

    private func makeKeyFileItem(_ keyFileRef: URLReference) -> DatabaseKeyFormItem {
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
            handler: { [weak self] in
                self?._didPressSelectKeyFile()
            }
        )
        return .keyFile(config)
    }

    private func makeHardwareKeyItem(_ hardwareKey: HardwareKey) -> DatabaseKeyFormItem {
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
            handler: { [weak self] in
                self?._didPressSelectHardwareKey()
            }
        )
        return .hardwareKey(config)
    }

    private func makeAdvancedOptionsItem() -> DatabaseKeyFormItem {
        let addKeyFileHandler: (() -> Void)?
        if keyFileRef == nil {
            addKeyFileHandler = { [weak self] in
                self?._didPressSelectKeyFile()
            }
        } else {
            addKeyFileHandler = nil
        }

        let addHardwareKeyHandler: (() -> Void)?
        if hardwareKey == nil {
            addHardwareKeyHandler = { [weak self] in
                self?._didPressSelectHardwareKey()
            }
        } else {
            addHardwareKeyHandler = nil
        }

        let config = AdvancedOptionsCell.Config(
            title: LString.titleAdvancedUnlockOptions,
            didPressAddKeyFile: addKeyFileHandler,
            didPressAddHardwareKey: addHardwareKeyHandler
        )
        return .advancedOptions(config)
    }
}
