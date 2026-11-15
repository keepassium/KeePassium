//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
// 
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import KeePassiumLib

class ProtectedTextField: ValidatingTextField {
    private let horizontalInsets = CGFloat(8.0)
    private let verticalInsets = CGFloat(2.0)
    private let unhideImage = UIImage.symbol(.eye)!
    private let hideImage = UIImage.symbol(.eyeFill)!
    private let toggleSymbolConfig = UIImage.SymbolConfiguration(textStyle: .body, scale: .medium)

    public var onSecureTextEntryChanged: ((_ isSecureTextEntry: Bool) -> Void)?

    private var toggleButton: UIButton!
    private var originalContentType: UITextContentType?
    private var originalAutocorrectionType: UITextAutocorrectionType = .default
    private var qualityIndicator: UIProgressView!

    public var quality: PasswordQuality? {
        didSet {
            updateQualityIndicator()
        }
    }

    override var isSecureTextEntry: Bool {
        didSet {
            toggleButton?.isSelected = !isSecureTextEntry
            onSecureTextEntryChanged?(isSecureTextEntry)
        }
    }
    var isToggleEnabled: Bool {
        get { toggleButton.isEnabled }
        set { toggleButton.isEnabled = newValue }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
    }

    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        setupView()
    }

    private func setupView() {
        setupVisibilityAccessory()
        allowAutoFillPrompt(Settings.current.acceptAutoFillInput)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(resetVisibility(_:)),
            name: UIScene.willDeactivateNotification,
            object: nil)
    }

    private func setupVisibilityAccessory() {
        var buttonConfig = UIButton.Configuration.plain()
        buttonConfig.imagePadding = 2
        buttonConfig.imageReservation = 32
        buttonConfig.baseBackgroundColor = .clear
        buttonConfig.background.backgroundColor = .clear
        buttonConfig.background.backgroundColorTransformer = nil
        buttonConfig.imagePlacement = .all
        buttonConfig.preferredSymbolConfigurationForImage = toggleSymbolConfig
        toggleButton = UIButton(configuration: buttonConfig)
        toggleButton.configurationUpdateHandler = { [self] button in
            if button.state.contains(.selected) {
                button.configuration?.image = hideImage
            } else {
                button.configuration?.image = unhideImage
            }
        }
        toggleButton.addTarget(self, action: #selector(toggleVisibility), for: .touchUpInside)
        toggleButton.translatesAutoresizingMaskIntoConstraints = false

        toggleButton.isSelected = !isSecureTextEntry
        toggleButton.isAccessibilityElement = true
        toggleButton.accessibilityLabel = LString.actionShowPassword
        self.rightView = toggleButton
        self.rightViewMode = .always
    }

    private func updateQualityIndicator() {
        guard let quality else {
            qualityIndicator?.removeFromSuperview()
            qualityIndicator = nil
            return
        }

        if qualityIndicator == nil {
            qualityIndicator = UIProgressView(frame: .zero)
            qualityIndicator.trackTintColor = .clear
            qualityIndicator.translatesAutoresizingMaskIntoConstraints = false
            addSubview(qualityIndicator)

            let d = ProcessInfo.isRunningOnMac ? 4.0 : 2.0
            NSLayoutConstraint.activate([
                qualityIndicator.leadingAnchor.constraint(equalTo: leadingAnchor, constant: d),
                qualityIndicator.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -d),
                qualityIndicator.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -d),
                qualityIndicator.heightAnchor.constraint(equalToConstant: d),
            ])
        }
        qualityIndicator.progressTintColor = quality.strengthColor
        qualityIndicator.progress = min(
            Float(quality.entropy) / Float(PasswordQuality.highestEntropyCutoff),
            1.0
        )
    }

    override func rightViewRect(forBounds bounds: CGRect) -> CGRect {
        let imageConfig = toggleSymbolConfig.withTraitCollection(traitCollection)
        let imageSize = hideImage.withConfiguration(imageConfig).size
        return CGRect(
            x: bounds.maxX - imageSize.width - 2 * horizontalInsets,
            y: bounds.midY - imageSize.height / 2 - verticalInsets,
            width: imageSize.width + 2 * horizontalInsets,
            height: imageSize.height + 2 * verticalInsets)
    }

    @objc
    func resetVisibility(_ sender: Any) {
        isSecureTextEntry = true
    }

    @objc
    func toggleVisibility(_ sender: Any) {
        isSecureTextEntry = !isSecureTextEntry
    }

    func allowAutoFillPrompt(_ allowed: Bool) {
        if allowed {
            if textContentType == .oneTimeCode {
                textContentType = originalContentType
            }
            if autocorrectionType == .no {
                autocorrectionType = originalAutocorrectionType
            }
        } else {
            originalContentType = textContentType
            originalAutocorrectionType = autocorrectionType
            textContentType = .oneTimeCode
            autocorrectionType = .no
        }
    }
}

extension LString {
    static let actionShowPassword = NSLocalizedString(
        "[ProtectedTextField] Show Password",
        value: "Show Password",
        comment: "Action/button to make password visible as plain-text")
}
