//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

final class PillButtonCell: UICollectionViewCell {
    typealias Handler = () -> Void

    private var itemConfig: Config!

    private let button: UIButton = {
        let button = UIButton()
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    static func makeRegistration() -> UICollectionView.CellRegistration<PillButtonCell, Config> {
        return UICollectionView.CellRegistration<PillButtonCell, Config> {
            cell, _, itemConfig in
            cell.configure(with: itemConfig)
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        focusEffect = nil
        contentView.addSubview(button)
        NSLayoutConstraint.activate([
            button.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 16),
            button.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            button.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            button.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -16),
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 50),
        ])
        button.addAction(UIAction { [weak self] _ in
            self?.itemConfig?.handler?()
        }, for: .touchUpInside)
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    override var preferredFocusEnvironments: [UIFocusEnvironment] {
        return [button]
    }

    func configure(with itemConfig: Config) {
        self.itemConfig = itemConfig

        var configuration: UIButton.Configuration
        switch itemConfig.style {
        case .filled: configuration = .filled()
        case .tinted: configuration = .tinted()
        case .bordered: configuration = .bordered()
        case .borderedProminent: configuration = .borderedProminent()
        case .plain: configuration = .plain()
        }
        configuration.title = itemConfig.title
        configuration.image = itemConfig.image
        configuration.cornerStyle = .capsule
        configuration.buttonSize = itemConfig.buttonSize
        if itemConfig.role == .destructive {
            configuration.baseBackgroundColor = .destructiveTint
        }
        button.configuration = configuration
        button.role = itemConfig.role
        button.isEnabled = itemConfig.isEnabled

        if itemConfig.isEnabled {
            accessibilityTraits.remove(.notEnabled)
        } else {
            accessibilityTraits.insert(.notEnabled)
        }
        accessibilityTraits.insert(.button)
    }
}

extension PillButtonCell {
    enum Style: Hashable {
        case filled
        case tinted
        case bordered
        case borderedProminent
        case plain
    }

    final class Config: ListItemConfig {
        var style: Style
        var role: UIButton.Role
        var buttonSize: UIButton.Configuration.Size
        var handler: Handler?

        init(
            title: String,
            image: UIImage? = nil,
            style: Style = .filled,
            role: UIButton.Role = .normal,
            buttonSize: UIButton.Configuration.Size = .large,
            isEnabled: Bool = true,
            handler: Handler? = nil
        ) {
            self.style = style
            self.role = role
            self.buttonSize = buttonSize
            self.handler = handler
            super.init(title: title, image: image, isEnabled: isEnabled)
        }

        override func isEqual(_ another: ListItemConfig?) -> Bool {
            guard let another = another as? Self else { return false }
            return super.isEqual(another)
                && self.style == another.style
                && self.role == another.role
                && self.buttonSize == another.buttonSize
        }

        override func hash(into hasher: inout Hasher) {
            super.hash(into: &hasher)
            hasher.combine(style)
            hasher.combine(role)
            hasher.combine(buttonSize)
        }
    }
}
