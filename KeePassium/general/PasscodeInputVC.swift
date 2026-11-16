//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
// 
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import KeePassiumLib
import LocalAuthentication

protocol PasscodeInputDelegate: AnyObject {
    func passcodeInputDidCancel(_ sender: PasscodeInputVC)

    func passcodeInput(_sender: PasscodeInputVC, canAcceptPasscode passcode: String) -> Bool

    func passcodeInput(_ sender: PasscodeInputVC, shouldTryPasscode passcode: String)

    func passcodeInput(_ sender: PasscodeInputVC, didEnterPasscode passcode: String)

    func passcodeInputDidRequestBiometrics(_ sender: PasscodeInputVC)
}

extension PasscodeInputDelegate {
    func passcodeInputDidCancel(_ sender: PasscodeInputVC) {}
    func passcodeInput(_sender: PasscodeInputVC, canAcceptPasscode passcode: String) -> Bool {
        return passcode.count > 0
    }
    func passcodeInput(_ sender: PasscodeInputVC, shouldTryPasscode passcode: String) {}
    func passcodeInput(_ sender: PasscodeInputVC, didEnterPasscode: String) {}
    func passcodeInputDidRequestBiometrics(_ sender: PasscodeInputVC) {}
}

final class PasscodeInputVC: UIViewController {

    public enum Mode {
        case setup
        case change
        case verification
    }

    public let mode: Mode
    public var shouldActivateKeyboard = true
    public var isCancelAllowed = true
    public var isBiometricsAllowed = false {
        didSet { refreshBiometricsButton() }
    }

    weak var delegate: PasscodeInputDelegate?
    private var nextKeyboardType = Settings.PasscodeKeyboardType.alphanumeric
    private var shouldRefreshKeyboardLayout = false

    private lazy var instructionsLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .headline)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .label
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    private lazy var passcodeTextField: ProtectedTextField = {
        let field = ProtectedTextField()
        field.placeholder = LString.appPasscodePlaceholder
        field.clearsOnBeginEditing = true
        field.font = .preferredFont(forTextStyle: .body)
        field.adjustsFontForContentSizeCategory = true
        field.textColor = .label
        field.backgroundColor = .secondarySystemGroupedBackground
        field.validBackgroundColor = field.backgroundColor
        field.invalidBackgroundColor = field.backgroundColor
        field.autocorrectionType = .no
        field.spellCheckingType = .no
        field.returnKeyType = .continue
        field.isSecureTextEntry = true
        field.textContentType = .password
        field.allowAutoFillPrompt(Settings.current.acceptAutoFillInput)
        if #available(iOS 26, *) {
            field.borderStyle = .none
            field.cornerConfiguration = .capsule()
            field.leftTextInset = 16
        } else {
            field.borderStyle = .roundedRect
            field.layer.cornerRadius = Self.legacyCornerRadius
        }
        return field
    }()

    private lazy var mainButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.titleLineBreakMode = .byWordWrapping
        config.titleAlignment = .center
        Self.setCornerStyle(&config)
        config.titleTextAttributesTransformer = .init { attributes in
            var attributes = attributes
            attributes.font = .preferredFont(forTextStyle: .body)
            return attributes
        }
        let button = UIButton(configuration: config)
        button.addTarget(self, action: #selector(didPressMainButton), for: .touchUpInside)
        return button
    }()

    private lazy var useBiometricsButton: UIButton = {
        var config = UIButton.Configuration.filled()
        Self.setCornerStyle(&config)
        config.preferredSymbolConfigurationForImage = .init(textStyle: .body, scale: .large)
        let button = UIButton(configuration: config)
        button.setContentHuggingPriority(.defaultLow + 1, for: .horizontal)
        button.addTarget(self, action: #selector(didPressUseBiometricsButton), for: .touchUpInside)
        return button
    }()

    private static let legacyCornerRadius = 5.0

    private static func setCornerStyle(_ config: inout UIButton.Configuration) {
        if #available(iOS 26, *) {
            config.cornerStyle = .capsule
        } else {
            config.cornerStyle = .fixed
            config.background.cornerRadius = legacyCornerRadius
        }
    }

    private lazy var buttonsStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [mainButton, useBiometricsButton])
        stack.axis = .horizontal
        stack.spacing = 8
        return stack
    }()

    private lazy var hintLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        label.isHidden = true
        return label
    }()

    private lazy var switchKeyboardButton: UIButton = {
        var config = UIButton.Configuration.plain()
        config.contentInsets.leading = 0
        config.contentInsets.top = 16
        config.titleTextAttributesTransformer = .init { attributes in
            var attributes = attributes
            attributes.font = .preferredFont(forTextStyle: .footnote)
            return attributes
        }
        let button = UIButton(configuration: config)
        button.addTarget(self, action: #selector(didPressSwitchKeyboard), for: .touchUpInside)
        return button
    }()

    init(mode: Mode) {
        self.mode = mode
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = .systemGroupedBackground
        setupLayout()

        if isCancelAllowed {
            assert(self.navigationController != nil, "Must be wrapped in a navigation controller")
            navigationItem.leftBarButtonItem = UIBarButtonItem(
                barButtonSystemItem: .cancel,
                target: self,
                action: #selector(didPressCancelButton))
        }
        (navigationController ?? self).presentationController?.delegate = self

        passcodeTextField.delegate = self
        passcodeTextField.validityDelegate = self

        switch mode {
        case .setup, .change:
            instructionsLabel.text = LString.titleSetupAppPasscode
            mainButton.configuration?.title = LString.actionSavePasscode
            passcodeTextField.isWatchdogAware = true
        case .verification:
            instructionsLabel.text = LString.titleUnlockTheApp
            mainButton.configuration?.title = LString.actionUnlock
            passcodeTextField.isWatchdogAware = false
        }
        setupKeyCommands()
        setKeyboardType(Settings.current.passcodeKeyboardType)
    }

    private func setupLayout() {
        let subviews: [UIView] = [
            instructionsLabel,
            passcodeTextField,
            buttonsStack,
            hintLabel,
            switchKeyboardButton,
        ]
        subviews.forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }

        let margins = view.layoutMarginsGuide
        let centeringGuide = UILayoutGuide()
        view.addLayoutGuide(centeringGuide)
        let fieldCenterY = passcodeTextField.centerYAnchor.constraint(equalTo: centeringGuide.centerYAnchor)
        fieldCenterY.priority = UILayoutPriority(500)

        let biometricsButtonAspect = useBiometricsButton.widthAnchor.constraint(
            equalTo: useBiometricsButton.heightAnchor)
        biometricsButtonAspect.priority = .required

        NSLayoutConstraint.activate([
            centeringGuide.topAnchor.constraint(equalTo: view.topAnchor),
            centeringGuide.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),

            instructionsLabel.topAnchor.constraint(
                greaterThanOrEqualToSystemSpacingBelow: margins.topAnchor,
                multiplier: 1),
            instructionsLabel.leadingAnchor.constraint(greaterThanOrEqualTo: margins.leadingAnchor),
            instructionsLabel.trailingAnchor.constraint(lessThanOrEqualTo: margins.trailingAnchor),
            instructionsLabel.centerXAnchor.constraint(equalTo: passcodeTextField.centerXAnchor),

            passcodeTextField.topAnchor.constraint(equalTo: instructionsLabel.bottomAnchor, constant: 16),
            passcodeTextField.centerXAnchor.constraint(equalTo: margins.centerXAnchor),
            fieldCenterY,
            passcodeTextField.widthAnchor.constraint(equalToConstant: 300),
            passcodeTextField.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),

            buttonsStack.topAnchor.constraint(equalTo: passcodeTextField.bottomAnchor, constant: 8),
            buttonsStack.centerXAnchor.constraint(equalTo: margins.centerXAnchor),
            buttonsStack.widthAnchor.constraint(equalTo: passcodeTextField.widthAnchor),
            mainButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            biometricsButtonAspect,

            hintLabel.topAnchor.constraint(equalTo: buttonsStack.bottomAnchor, constant: 8),
            hintLabel.centerXAnchor.constraint(equalTo: margins.centerXAnchor),
            hintLabel.widthAnchor.constraint(lessThanOrEqualTo: buttonsStack.widthAnchor),

            switchKeyboardButton.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),
            switchKeyboardButton.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
            switchKeyboardButton.trailingAnchor.constraint(lessThanOrEqualTo: margins.trailingAnchor),
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        assert(!isCancelAllowed || navigationController != nil, "Cancel button requires a navigation controller")
        mainButton.isEnabled = passcodeTextField.isValid
        refreshBiometricsButton()

        if shouldActivateKeyboard {
            showKeyboard()
        }
        super.viewWillAppear(animated)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if shouldActivateKeyboard {
            showKeyboard()
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()

        let keyboardFrame = view.keyboardLayoutGuide.layoutFrame
        if (keyboardFrame.minX > 0 || keyboardFrame.height >= view.bounds.height)
            && !shouldRefreshKeyboardLayout
        {
            shouldRefreshKeyboardLayout = true
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                shouldRefreshKeyboardLayout = false
                if passcodeTextField.isFirstResponder {
                    passcodeTextField.reloadInputViews()
                }
            }
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        view.endEditing(true)
    }

    private func setupKeyCommands() {
        switch mode {
        case .verification:
            let useBiometricsCommand = UIKeyCommand(
                input: UIKeyCommand.inputEscape,
                modifierFlags: [],
                action: #selector(didPressUseBiometricsButton)
            )
            addKeyCommand(useBiometricsCommand)
        case .setup, .change:
            let cancelCommand = UIKeyCommand(
                input: UIKeyCommand.inputEscape,
                modifierFlags: [],
                action: #selector(didPressCancelButton)
            )
            addKeyCommand(cancelCommand)
        }
    }

    private func refreshBiometricsButton() {
        guard isViewLoaded else { return }

        useBiometricsButton.isHidden = !isBiometricsAllowed

        let biometryType = LAContext.getBiometryType()
        useBiometricsButton.configuration?.image = .symbol(biometryType.symbolName)
        useBiometricsButton.accessibilityLabel = biometryType.name

        let showMacOSBiometricHint = ProcessInfo.isRunningOnMac
            && !useBiometricsButton.isHidden
            && mode == .verification
        if showMacOSBiometricHint {
            hintLabel.isHidden = false
            hintLabel.text = LString.hintPressEscForTouchID
        }
    }

    public func showKeyboard() {
        view.window?.makeKey()
        passcodeTextField.becomeFirstResponderWhenSafe()
    }

    private func setKeyboardType(_ type: Settings.PasscodeKeyboardType) {
        if ProcessInfo.isRunningOnMac || UIDevice.current.userInterfaceIdiom == .pad {
            switchKeyboardButton.isHidden = true
            return
        }

        Settings.current.passcodeKeyboardType = type
        let nextKeyboardTitle: String
        switch type {
        case .numeric:
            passcodeTextField.keyboardType = .numberPad
            nextKeyboardType = .alphanumeric
            nextKeyboardTitle = LString.actionSwitchToAlphanumericKeyboard
        case .alphanumeric:
            passcodeTextField.keyboardType = .asciiCapable
            nextKeyboardType = .numeric
            nextKeyboardTitle = LString.actionSwitchToDigitalKeyboard
        }
        passcodeTextField.reloadInputViews()
        switchKeyboardButton.configuration?.title = nextKeyboardTitle
    }

    public func animateWrongPassccode() {
        passcodeTextField.shake()
        passcodeTextField.selectAll(nil)
    }

    @objc
    private func didPressCancelButton() {
        guard isCancelAllowed else {
            return
        }
        delegate?.passcodeInputDidCancel(self)
    }

    @objc
    private func didPressMainButton() {
        let passcode = passcodeTextField.text ?? ""

        switch mode {
        case .verification:
            delegate?.passcodeInput(self, didEnterPasscode: passcode)
        case .setup, .change:
            verifyNewPasscode(success: { [weak self] in
                guard let self else { return }
                delegate?.passcodeInput(self, didEnterPasscode: passcode)
            })
        }
    }

    private func verifyNewPasscode(success successHandler: @escaping () -> Void) {
        assert(mode != .verification, "Should check only newly defined passcodes")

        let entropy = Float(passcodeTextField.quality?.entropy ?? 0)
        let length = passcodeTextField.text?.count ?? 0
        guard ManagedAppConfig.shared.isAcceptableAppPasscode(length: length, entropy: entropy) else {
            Diag.warning("App passcode strength does not meet organization's requirements")
            showNotification(
                LString.orgRequiresStrongerPasscode,
                title: nil,
                image: .symbol(.managedParameter)?.withTintColor(.iconTint, renderingMode: .alwaysOriginal),
                hidePrevious: true,
                duration: 3
            )
            return
        }
        successHandler()
    }

    private func refreshPasscodeQualityWarning(_ quality: PasswordQuality?) {
        switch mode {
        case .setup, .change:
            guard let quality else {
                hintLabel.isHidden = true
                return
            }
            let isGoodEnough = Float(quality.entropy) > PasswordQuality.minAppPasscodeEntropy
            hintLabel.isHidden = isGoodEnough
            hintLabel.text = String.localizedStringWithFormat(
                LString.Warning.iconWithMessageTemplate,
                LString.appPasscodeTooWeak
            )
        default:
            return
        }
    }
    @objc
    private func didPressSwitchKeyboard() {
        setKeyboardType(nextKeyboardType)
    }

    @objc
    private func didPressUseBiometricsButton() {
        guard useBiometricsButton.isEnabled && !useBiometricsButton.isHidden else {
            return
        }
        delegate?.passcodeInputDidRequestBiometrics(self)
    }
}

extension PasscodeInputVC: UITextFieldDelegate, ValidatingTextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        guard passcodeTextField.isValid else {
            return false
        }
        didPressMainButton()
        return false
    }

    func validatingTextFieldShouldValidate(_ sender: ValidatingTextField) -> Bool {
        let passcode = passcodeTextField.text ?? ""
        let isAcceptable = delegate?.passcodeInput(_sender: self, canAcceptPasscode: passcode) ?? false
        mainButton.isEnabled = isAcceptable
        return isAcceptable
    }

    func validatingTextField(_ sender: ValidatingTextField, textDidChange text: String) {
        switch mode {
        case .change, .setup:
            passcodeTextField.quality = nil
            PasswordQuality.estimate(for: text) { [weak self] quality in
                guard let self else { return }
                passcodeTextField.quality = quality
                refreshPasscodeQualityWarning(quality)
            }
        case .verification:
            guard sender.isValid else {
                return
            }
            if !Settings.current.isLockAllDatabasesOnFailedPasscode {
                delegate?.passcodeInput(self, shouldTryPasscode: text)
            }
        }
    }
}

extension PasscodeInputVC: UIAdaptivePresentationControllerDelegate {
    func presentationControllerShouldDismiss(_ presentationController: UIPresentationController) -> Bool {
        return isCancelAllowed
    }

    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        didPressCancelButton()
    }
}

extension LString {
    public static let appPasscodeTooWeak = NSLocalizedString(
        "[AppLock/weakPasscodeWarning]",
        value: "This passcode is easy to guess. Try entering a stronger one.",
        comment: "Notification when user tries to set up too weak an app protection passcode.")
    public static let appPasscodePlaceholder = NSLocalizedString(
        "[AppLock/passcodePlaceholder]",
        value: "Passcode",
        comment: "Placeholder for the app protection passcode field.")
}
