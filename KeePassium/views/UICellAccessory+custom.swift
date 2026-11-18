//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib

extension UICellAccessory {
    static func premiumFeatureIndicator() -> UICellAccessory {
        let imageView = UIImageView(image: .symbol(
            .starFill,
            accessibilityLabel: LString.premiumFeatureGenericTitle
        ))
        imageView.isAccessibilityElement = true
        imageView.accessibilityTraits = [.staticText]
        imageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .body, scale: .default)
        return UICellAccessory.customView(configuration: .init(
            customView: imageView,
            placement: .trailing(),
            tintColor: .systemYellow
        ))
    }

    static func passkeyPresenceIndicator(isUsable: Bool) -> UICellAccessory {
        let image: UIImage?
        if isUsable {
            image = .symbol(
                .passkey,
                tint: .secondaryLabel,
                accessibilityLabel: LString.A11y.containsPasskey)
        } else {
            image = .symbol(
                .passkeyBroken,
                tint: .errorMessage,
                accessibilityLabel: LString.A11y.containsIncompatiblePasskey)
        }
        let imageView = UIImageView(image: image)
        imageView.isAccessibilityElement = true
        imageView.accessibilityTraits = [.staticText]
        imageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .body, scale: .default)
        return UICellAccessory.customView(configuration: .init(customView: imageView, placement: .trailing()))
    }

    static func attachmentPresenceIndicator() -> UICellAccessory {
        let imageView = UIImageView(image: .symbol(
            .paperclip,
            tint: .secondaryLabel,
            accessibilityLabel: LString.A11y.containsAttachments
        ))
        imageView.isAccessibilityElement = true
        imageView.accessibilityTraits = [.staticText]
        imageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .body, scale: .default)
        return UICellAccessory.customView(configuration: .init(customView: imageView, placement: .trailing()))
    }

    static func expiredItemIndicator() -> UICellAccessory {
        let imageView = UIImageView(image: .symbol(
            .clockBadgeXmark,
            tint: .secondaryLabel,
            accessibilityLabel: LString.A11y.isExpired
        ))
        imageView.isAccessibilityElement = true
        imageView.accessibilityTraits = [.staticText]
        imageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .body, scale: .default)
        return UICellAccessory.customView(configuration: .init(customView: imageView, placement: .trailing()))
    }

    static func otpPresenceIndicator() -> UICellAccessory {
        let imageView = UIImageView(image: .symbol(
            .oneTimePassword,
            tint: .secondaryLabel,
            accessibilityLabel: LString.A11y.containsOTP
        ))
        imageView.isAccessibilityElement = true
        imageView.accessibilityTraits = [.staticText]
        imageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .body, scale: .default)
        return UICellAccessory.customView(configuration: .init(customView: imageView, placement: .trailing()))
    }

    static func externalLink(accessibilityLabel: String? = nil) -> UICellAccessory {
        let imageView = UIImageView(image: .symbol(.externalLink, tint: .secondaryLabel))
        imageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .body, scale: .default)
        imageView.isAccessibilityElement = accessibilityLabel != nil
        imageView.accessibilityLabel = accessibilityLabel
        imageView.accessibilityTraits = [.staticText]
        return UICellAccessory.customView(configuration: .init(customView: imageView, placement: .trailing()))
    }

    static func otpCode(
        generator: TOTPGenerator,
        mode displayMode: OTPDisplayMode,
        onTap: ((_ otpCode: String) -> Void)?
    ) -> UICellAccessory {
        let accessoryView: UIView
        switch displayMode {
        case .protected:
            accessoryView = OTPButton(generator: generator, protected: true, onTap: onTap)
        case .visible, .prominent:
            accessoryView = OTPButton(generator: generator, protected: false, onTap: onTap)
        }
        accessoryView.accessibilityLabel = LString.fieldOTP
        return UICellAccessory.customView(configuration: .init(
            customView: accessoryView,
            placement: .trailing(displayed: .always),
            maintainsFixedSize: false
        ))
    }

    static func protectionToggle(
        isOn: Bool,
        isEnabled: Bool = true,
        accessibilityLabel: String? = nil,
        onToggle: ((_ isOn: Bool) -> Void)?
    ) -> UICellAccessory {
        let unhideImage = UIImage.symbol(.eye)
        let hideImage = UIImage.symbol(.eyeFill)

        var buttonConfig = UIButton.Configuration.plain()
        buttonConfig.contentInsets = .zero
        buttonConfig.baseBackgroundColor = .clear
        buttonConfig.background.backgroundColor = .clear
        buttonConfig.background.backgroundColorTransformer = nil
        buttonConfig.preferredSymbolConfigurationForImage = .init(textStyle: .body, scale: .medium)

        let button = ExpandedHitAreaButton(configuration: buttonConfig)
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.setContentHuggingPriority(.required, for: .vertical)
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        button.setContentCompressionResistancePriority(.required, for: .vertical)
        button.configurationUpdateHandler = { button in
            button.configuration?.image = button.isSelected ? hideImage : unhideImage
        }
        button.addAction(
            UIAction { [weak button] _ in
                guard let button else { return }
                button.isSelected.toggle()
                onToggle?(!button.isSelected)
            },
            for: .touchUpInside)
        button.isSelected = !isOn
        button.isEnabled = isEnabled
        button.isAccessibilityElement = true
        button.accessibilityLabel = accessibilityLabel ?? LString.actionShowInPlainText
        button.sizeToFit()

        return .customView(configuration: .init(
            customView: button,
            placement: .trailing(displayed: .always)
        ))
    }

    static func smartGroupIndicator(isAccessibilityElement: Bool = true) -> UICellAccessory {
        let imageView = UIImageView(image: .symbol(
            .smartGroup,
            tint: .secondaryLabel,
            accessibilityLabel: LString.titleSmartGroup
        ))
        imageView.isAccessibilityElement = isAccessibilityElement
        imageView.accessibilityTraits = [.staticText]
        imageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .body, scale: .default)
        return UICellAccessory.customView(configuration: .init(customView: imageView, placement: .trailing()))
    }

    static func clearMasterKeyButton(onTap: @escaping () -> Void) -> UICellAccessory {
        var buttonConfig = UIButton.Configuration.plain()
        buttonConfig.buttonSize = .small
        buttonConfig.image = .symbol(.xmark)
        let button = ExpandedHitAreaButton(
            configuration: buttonConfig,
            primaryAction: UIAction { _ in onTap() }
        )
        button.accessibilityLabel = LString.actionForgetMasterKey
        return .customView(configuration: .init(customView: button, placement: .trailing()))
    }
}

private final class ExpandedHitAreaButton: UIButton {
    private static let minHitWidth: CGFloat = 44

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        guard let superview else {
            return super.point(inside: point, with: event)
        }
        let dx = max(0, Self.minHitWidth - bounds.width) / 2
        let superBounds = convert(superview.bounds, from: superview)
        var minX = bounds.minX - dx
        var maxX = bounds.maxX + dx
        if effectiveUserInterfaceLayoutDirection == .rightToLeft {
            minX = superBounds.minX
        } else {
            maxX = superBounds.maxX
        }
        let hitArea = CGRect(
            x: minX,
            y: superBounds.minY,
            width: maxX - minX,
            height: superBounds.height
        )
        return hitArea.contains(point)
    }
}
