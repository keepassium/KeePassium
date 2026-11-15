//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

final class PremiumFooterCell: UICollectionViewCell {
    private static let textStyle: UIFont.TextStyle = .footnote

    struct Config {
        let text: String?
        let onTermsTap: () -> Void
        let onPrivacyPolicyTap: () -> Void
    }

    static func makeRegistration() -> UICollectionView.CellRegistration<PremiumFooterCell, Config> {
        return UICollectionView.CellRegistration<PremiumFooterCell, Config> { cell, _, config in
            cell.configure(with: config)
        }
    }

    private var config: Config?

    private let bodyLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: textStyle)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.textAlignment = .natural
        label.numberOfLines = 0
        return label
    }()

    private let termsButton = makeLinkButton(title: LString.premiumTermsAndConditions)
    private let privacyPolicyButton = makeLinkButton(title: LString.premiumPrivacyPolicy)

    override init(frame: CGRect) {
        super.init(frame: frame)

        let linksStack = UIStackView(arrangedSubviews: [termsButton, privacyPolicyButton])
        linksStack.axis = .horizontal
        linksStack.spacing = 8
        linksStack.alignment = .center

        let rootStack = UIStackView(arrangedSubviews: [bodyLabel, linksStack])
        rootStack.axis = .vertical
        rootStack.alignment = .center
        rootStack.spacing = 8

        contentView.addSubview(rootStack)
        rootStack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            rootStack.topAnchor.constraint(equalTo: contentView.topAnchor),
            rootStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            rootStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            rootStack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
        ])

        termsButton.addAction(
            UIAction { [weak self] _ in self?.config?.onTermsTap() },
            for: .touchUpInside
        )
        privacyPolicyButton.addAction(
            UIAction { [weak self] _ in self?.config?.onPrivacyPolicyTap() },
            for: .touchUpInside
        )
        focusEffect = nil
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var preferredFocusEnvironments: [UIFocusEnvironment] {
        return [termsButton, privacyPolicyButton]
    }

    private static func makeLinkButton(title: String) -> UIButton {
        var buttonConfig = UIButton.Configuration.plain()
        buttonConfig.attributedTitle = AttributedString(
            title,
            attributes: AttributeContainer([.font: UIFont.preferredFont(forTextStyle: Self.textStyle)])
        )
        return UIButton(configuration: buttonConfig)
    }

    func configure(with config: Config) {
        self.config = config
        bodyLabel.text = config.text
        bodyLabel.setHiddenIfNecessary(config.text?.isEmpty ?? true)
    }
}
