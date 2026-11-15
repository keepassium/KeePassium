//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

enum PremiumBanner {
    case rentToOwn
    case versionPurchase

    var symbolName: SymbolName {
        switch self {
        case .rentToOwn:
            return .gift
        case .versionPurchase:
            return .exclamationMarkCircle
        }
    }

    var text: String {
        switch self {
        case .rentToOwn:
            return LString.premiumBannerRentToOwnText
        case .versionPurchase:
            return LString.premiumBannerVersionPurchaseText
        }
    }

    var actionTitle: String {
        return LString.premiumHowItWorks
    }
}

final class PremiumBannerView: UIView {
    private static let cornerRadius: CGFloat = PremiumPlanCell.cornerRadius

    private static let textStyle: UIFont.TextStyle = .callout
    private static let buttonPadding: CGFloat = 8

    var actionHandler: (() -> Void)?

    private let iconView = UIImageView()
    private let bannerStack = UIStackView()
    private let textLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: textStyle)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        return label
    }()
    private let actionButton: UIButton = {
        var buttonConfig = UIButton.Configuration.plain()
        buttonConfig.contentInsets = .init(
            top: buttonPadding,
            leading: 0,
            bottom: buttonPadding,
            trailing: buttonPadding
        )
        let button = UIButton(configuration: buttonConfig)
        return button
    }()

    init() {
        super.init(frame: .zero)
        setupViews()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    var orderedAccessibilityElements: [Any] {
        if actionButton.isHidden {
            return [textLabel]
        }
        return [textLabel, actionButton]
    }

    var actionAccessibilityElement: Any? {
        return actionButton.isHidden ? nil : actionButton
    }

    func configure(symbolName: SymbolName, text: String, actionTitle: String? = nil) {
        iconView.image = .symbol(symbolName)
        textLabel.text = text

        if let actionTitle {
            var buttonConfig = actionButton.configuration ?? .plain()
            buttonConfig.attributedTitle = AttributedString(
                actionTitle,
                attributes: AttributeContainer([
                    .font: UIFont.preferredFont(forTextStyle: Self.textStyle)
                ])
            )
            actionButton.configuration = buttonConfig
        }
        let isActionHidden = (actionTitle == nil)
        if actionButton.isHidden != isActionHidden {
            actionButton.isHidden = isActionHidden
        }

        let buttonPaddingCompensation = isActionHidden ? 0 : Self.buttonPadding
        bannerStack.directionalLayoutMargins = NSDirectionalEdgeInsets(
            top: 12,
            leading: 16,
            bottom: 12 - buttonPaddingCompensation,
            trailing: 16)
        iconView.transform = isActionHidden
            ? .identity
            : CGAffineTransform(translationX: 0, y: -buttonPaddingCompensation / 2)
    }

    private func setupViews() {
        iconView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(scale: .large)
        iconView.tintColor = .tintColor
        iconView.setContentHuggingPriority(.required, for: .horizontal)
        iconView.isAccessibilityElement = false

        let textStack = UIStackView(arrangedSubviews: [textLabel, actionButton])
        textStack.axis = .vertical
        textStack.alignment = .leading
        textStack.spacing = 4 - Self.buttonPadding

        bannerStack.addArrangedSubview(iconView)
        bannerStack.addArrangedSubview(textStack)
        bannerStack.axis = .horizontal
        bannerStack.alignment = .center
        bannerStack.spacing = 16
        bannerStack.isLayoutMarginsRelativeArrangement = true
        bannerStack.directionalLayoutMargins =
            NSDirectionalEdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16)

        addSubview(bannerStack)
        bannerStack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            bannerStack.topAnchor.constraint(equalTo: topAnchor),
            bannerStack.leadingAnchor.constraint(equalTo: leadingAnchor),
            bannerStack.trailingAnchor.constraint(equalTo: trailingAnchor),
            bannerStack.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])

        actionButton.setContentHuggingPriority(.required, for: .vertical)
        actionButton.addAction(
            UIAction { [weak self] _ in self?.actionHandler?() },
            for: .touchUpInside
        )

        backgroundColor = .quaternarySystemFill
        layer.cornerRadius = Self.cornerRadius
        layer.cornerCurve = .continuous
        borderColor = .separator
        borderWidth = 1
    }
}
