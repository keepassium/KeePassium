//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

struct ErrorMessageAction {
    typealias Handler = () -> Void

    let title: String
    let isLink: Bool
    let handler: Handler

    init(title: String, isLink: Bool = false, handler: @escaping Handler) {
        self.title = title
        self.isLink = isLink
        self.handler = handler
    }
}

final class ErrorMessageCell: UICollectionViewListCell {
    final class Config: ListItemConfig {
        let message: String
        let action: ErrorMessageAction?

        init(message: String, image: UIImage? = nil, action: ErrorMessageAction?) {
            self.message = message
            self.action = action
            super.init(title: message, image: image, isEnabled: true)
        }

        override func isEqual(_ another: ListItemConfig?) -> Bool {
            guard let another = another as? Config else { return false }
            return message == another.message
                && image == another.image
                && action?.title == another.action?.title
        }

        override func hash(into hasher: inout Hasher) {
            hasher.combine(message)
            hasher.combine(image)
            hasher.combine(action?.title)
        }
    }

    private let iconView = UIImageView()
    private let messageLabel = UILabel(nil, textStyle: .body, color: .destructiveTint, numberOfLines: 0)
    private let actionButton = UIButton(type: .system)
    private var action: ErrorMessageAction?
    private var glassView: UIVisualEffectView?
    private var glassEffect: UIVisualEffect?

    private var messageBottomConstraint: NSLayoutConstraint!
    private var actionTopConstraint: NSLayoutConstraint!
    private var actionBottomConstraint: NSLayoutConstraint!

    static func makeRegistration() -> UICollectionView.CellRegistration<ErrorMessageCell, Config> {
        .init { cell, _, config in
            cell.messageLabel.text = config.message
            cell.iconView.image = config.image ?? .symbol(.exclamationMarkTriangle)
            cell.setAction(config.action)
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        iconView.translatesAutoresizingMaskIntoConstraints = false
        messageLabel.translatesAutoresizingMaskIntoConstraints = false
        actionButton.translatesAutoresizingMaskIntoConstraints = false

        iconView.preferredSymbolConfiguration = .init(textStyle: .body, scale: .large)
        iconView.tintColor = .destructiveTint
        iconView.setContentHuggingPriority(.required, for: .horizontal)

        messageLabel.lineBreakMode = .byWordWrapping
        messageLabel.setContentCompressionResistancePriority(.required, for: .vertical)

        var buttonConfig = UIButton.Configuration.plain()
        buttonConfig.contentInsets = .init(top: 8, leading: 0, bottom: 8, trailing: 0)
        buttonConfig.background = .clear()
        buttonConfig.titleAlignment = .leading
        buttonConfig.titleTextAttributesTransformer = .init { attributes in
            var attributes = attributes
            attributes.font = .preferredFont(forTextStyle: .body)
            return attributes
        }
        actionButton.configuration = buttonConfig
        actionButton.clipsToBounds = false
        actionButton.contentHorizontalAlignment = .leading
        actionButton.setContentCompressionResistancePriority(.required, for: .vertical)
        actionButton.addAction(
            UIAction { [weak self] _ in self?.action?.handler() },
            for: .touchUpInside)

        contentView.addSubview(iconView)
        contentView.addSubview(messageLabel)
        contentView.addSubview(actionButton)

        var contentMargins = contentView.directionalLayoutMargins
        contentMargins.top = 12
        contentMargins.bottom = 12
        contentView.directionalLayoutMargins = contentMargins

        let margins = contentView.layoutMarginsGuide
        messageBottomConstraint = messageLabel.bottomAnchor.constraint(equalTo: margins.bottomAnchor)
        actionTopConstraint = actionButton.topAnchor.constraint(equalTo: messageLabel.bottomAnchor)
        actionBottomConstraint = actionButton.bottomAnchor.constraint(
            equalTo: margins.bottomAnchor,
            constant: buttonConfig.contentInsets.bottom
        )
        NSLayoutConstraint.activate([
            iconView.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
            iconView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            iconView.topAnchor.constraint(greaterThanOrEqualTo: margins.topAnchor),
            iconView.bottomAnchor.constraint(lessThanOrEqualTo: margins.bottomAnchor),

            messageLabel.topAnchor.constraint(equalTo: margins.topAnchor),
            messageLabel.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 16),
            messageLabel.trailingAnchor.constraint(equalTo: margins.trailingAnchor),

            actionButton.leadingAnchor.constraint(equalTo: messageLabel.leadingAnchor),
            actionButton.trailingAnchor.constraint(equalTo: messageLabel.trailingAnchor),
            messageBottomConstraint,
        ])

        automaticallyUpdatesBackgroundConfiguration = false
        var background = UIBackgroundConfiguration.listGroupedCell()
        let tintColor = UIColor.destructiveTint.withAlphaComponent(0.3)
        if #available(iOS 26, *) {
            let glassEffect = UIGlassEffect()
            glassEffect.tintColor = tintColor
            let glassView = UIVisualEffectView(effect: glassEffect)
            glassView.cornerConfiguration = .corners(radius: .containerConcentric(minimum: 16))
            background.customView = glassView
            background.backgroundColor = .clear
            self.glassView = glassView
            self.glassEffect = glassEffect
        } else {
            background.backgroundColor = tintColor
        }
        backgroundConfiguration = background

        isAccessibilityElement = false
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    override func apply(_ layoutAttributes: UICollectionViewLayoutAttributes) {
        super.apply(layoutAttributes)
        guard let glassView else { return }
        alpha = 1
        contentView.alpha = layoutAttributes.alpha
        if layoutAttributes.alpha > 0 {
            glassView.effect = glassEffect
        } else {
            glassView.effect = nil
        }
    }

    private func setAction(_ action: ErrorMessageAction?) {
        self.action = action
        let hasAction = action != nil

        if hasAction {
            messageBottomConstraint.isActive = false
            NSLayoutConstraint.activate([actionTopConstraint, actionBottomConstraint])
        } else {
            NSLayoutConstraint.deactivate([actionTopConstraint, actionBottomConstraint])
            messageBottomConstraint.isActive = true
        }
        actionButton.isHidden = !hasAction

        var buttonConfiguration = actionButton.configuration
        buttonConfiguration?.title = action?.title
        if action?.isLink == true {
            buttonConfiguration?.image = .symbol(.externalLink)
            buttonConfiguration?.imagePlacement = .trailing
            buttonConfiguration?.imagePadding = 4
            buttonConfiguration?.preferredSymbolConfigurationForImage = .init(scale: .small)
        } else {
            buttonConfiguration?.image = nil
        }
        actionButton.configuration = buttonConfiguration
        actionButton.accessibilityTraits = (action?.isLink == true) ? .link : .button
    }
}
