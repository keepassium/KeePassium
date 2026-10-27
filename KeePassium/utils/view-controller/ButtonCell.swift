//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

class ButtonCell: UICollectionViewListCell, InteractiveCell {
    typealias Handler = () -> Void

    static let minButtonHeight: CGFloat = 44
    private let vPadding: CGFloat = 0
    private let hPadding: CGFloat = 0

    private var itemConfig: Config!
    private let button = UIButton()

    class func makeRegistration<CellType: ButtonCell>()
        -> UICollectionView.CellRegistration<CellType, Config>
    {
        return UICollectionView.CellRegistration<CellType, Config> {
            cell, _, itemConfig in
            cell.configure(with: itemConfig)
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)

        contentView.addSubview(button)
        button.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            button.topAnchor.constraint(equalTo: contentView.topAnchor, constant: vPadding),
            button.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: hPadding),
            button.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -hPadding),
            button.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -vPadding),
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: Self.minButtonHeight),
        ])
        button.addAction(UIAction { [weak self] _ in
            self?.itemConfig?.handler?()
        }, for: .touchUpInside)

        automaticallyUpdatesContentConfiguration = false
        backgroundConfiguration = .clear()
        contentView.backgroundColor = .clear
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        let buttonRect = CGRect(
            x: hPadding - 1,
            y: vPadding - 1,
            width: bounds.width - (hPadding - 1) * 2,
            height: max(0, bounds.height - (vPadding - 1) * 2)
        )

        focusEffect = UIFocusHaloEffect(
            roundedRect: buttonRect,
            cornerRadius: button.cornerRadius,
            curve: .continuous
        )
    }

    override var keyCommands: [UIKeyCommand]? {[
        UIKeyCommand(input: "\r", modifierFlags: [], action: #selector(didPressPrimaryAction)),
        UIKeyCommand(input: " ", modifierFlags: [], action: #selector(didPressPrimaryAction)),
    ]}

    @objc private func didPressPrimaryAction(_ sender: Any) {
        Watchdog.shared.restart()
        performPrimaryAction()
    }

    func performPrimaryAction() {
        guard itemConfig?.isEnabled ?? false else { return }
        itemConfig?.handler?()
    }

    var canBeHighlighted: Bool {
        itemConfig?.isEnabled == true && itemConfig?.handler != nil
    }

    func configure(with itemConfig: Config) {
        self.itemConfig = itemConfig

        var configuration: UIButton.Configuration
        switch itemConfig.style {
        case .plain: configuration = .plain()
        case .filled: configuration = .filled()
        case .tinted: configuration = .tinted()
        case .bordered: configuration = .bordered()
        case .borderedProminent: configuration = .borderedProminent()
        case .prominentGlass:
            if #available(iOS 26.0, *) {
                configuration = .prominentGlass()
            } else {
                configuration = .borderedProminent()
            }
        }
        configuration.title = itemConfig.title
        configuration.subtitle = itemConfig.subtitle
        configuration.titleAlignment = .center
        configuration.image = itemConfig.image
        configuration.imagePadding = 8
        configuration.cornerStyle = itemConfig.cornerStyle
        if let buttonSize = itemConfig.buttonSize {
            configuration.buttonSize = buttonSize
        }
        configuration.showsActivityIndicator = itemConfig.showsActivityIndicator
        if itemConfig.role == .destructive {
            configuration.baseBackgroundColor = .destructiveTint
        }
        UIView.performWithoutAnimation {
            button.configuration = configuration
            button.role = itemConfig.role
            button.isEnabled = itemConfig.isEnabled
            button.layoutIfNeeded()
        }

        if itemConfig.isEnabled {
            accessibilityTraits.remove(.notEnabled)
        } else {
            accessibilityTraits.insert(.notEnabled)
        }
        accessibilityTraits.insert(.button)
    }
}

extension ButtonCell {
    enum Style: Hashable {
        case plain
        case filled
        case tinted
        case bordered
        case borderedProminent
        case prominentGlass
    }

    final class Config: ListItemConfig {
        var style: Style
        var role: UIButton.Role
        var buttonSize: UIButton.Configuration.Size?
        var cornerStyle: UIButton.Configuration.CornerStyle
        var showsActivityIndicator: Bool
        var handler: Handler?

        init(
            title: String,
            subtitle: String? = nil,
            image: UIImage? = nil,
            style: Style = .filled,
            role: UIButton.Role = .normal,
            buttonSize: UIButton.Configuration.Size? = nil,
            cornerStyle: UIButton.Configuration.CornerStyle = .dynamic,
            isEnabled: Bool = true,
            showsActivityIndicator: Bool = false,
            handler: Handler? = nil
        ) {
            self.style = style
            self.role = role
            self.buttonSize = buttonSize
            self.cornerStyle = cornerStyle
            self.showsActivityIndicator = showsActivityIndicator
            self.handler = handler
            super.init(title: title, subtitle: subtitle, image: image, isEnabled: isEnabled)
        }

        override func isEqual(_ another: ListItemConfig?) -> Bool {
            guard let another = another as? Self else { return false }
            return super.isEqual(another)
                && self.style == another.style
                && self.role == another.role
                && self.buttonSize == another.buttonSize
                && self.cornerStyle == another.cornerStyle
                && self.showsActivityIndicator == another.showsActivityIndicator
        }

        override func hash(into hasher: inout Hasher) {
            super.hash(into: &hasher)
            hasher.combine(style)
            hasher.combine(role)
            hasher.combine(buttonSize)
            hasher.combine(cornerStyle)
            hasher.combine(showsActivityIndicator)
        }
    }
}
