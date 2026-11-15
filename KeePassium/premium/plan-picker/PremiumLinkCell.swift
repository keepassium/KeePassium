//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

final class PremiumLinkCell: UICollectionViewCell, InteractiveCell {
    struct Config {
        enum Alignment {
            case leading
            case center
            case trailing
        }

        let title: String
        let textStyle: UIFont.TextStyle
        let isExpanded: Bool?
        let alignment: Alignment
        let isEnabled: Bool
        var showsActivityIndicator = false
        let onPress: () -> Void
    }

    var canBeHighlighted: Bool { true }

    static func makeRegistration() -> UICollectionView.CellRegistration<PremiumLinkCell, Config> {
        return UICollectionView.CellRegistration<PremiumLinkCell, Config> { cell, _, config in
            cell.configure(with: config)
        }
    }

    private var config: Config?

    private let button = UIButton()
    private var leadingConstraint: NSLayoutConstraint!
    private var centerConstraint: NSLayoutConstraint!
    private var trailingConstraint: NSLayoutConstraint!

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
        button.addAction(
            UIAction { [weak self] _ in self?.config?.onPress() },
            for: .touchUpInside
        )
    }

    private func setupView() {
        contentView.addSubview(button)
        button.translatesAutoresizingMaskIntoConstraints = false
        leadingConstraint = button.leadingAnchor.constraint(equalTo: contentView.leadingAnchor)
        centerConstraint = button.centerXAnchor.constraint(equalTo: contentView.centerXAnchor)
        trailingConstraint = button.trailingAnchor.constraint(equalTo: contentView.trailingAnchor)
        NSLayoutConstraint.activate([
            button.topAnchor.constraint(equalTo: contentView.topAnchor),
            button.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            button.leadingAnchor.constraint(greaterThanOrEqualTo: contentView.leadingAnchor),
            button.trailingAnchor.constraint(lessThanOrEqualTo: contentView.trailingAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        DispatchQueue.main.async { [self] in
            let focusRect = button.frame
            guard !focusRect.isEmpty else { return }
            let effect = UIFocusHaloEffect(
                roundedRect: focusRect,
                cornerRadius: 6,
                curve: .continuous
            )
            focusEffect = effect
        }
    }

    func performPrimaryAction() {
        guard config?.isEnabled ?? false else { return }
        config?.onPress()
    }

    func configure(with config: Config) {
        self.config = config

        var buttonConfig = UIButton.Configuration.plain()
        buttonConfig.attributedTitle = AttributedString(
            config.title,
            attributes: AttributeContainer([.font: UIFont.preferredFont(forTextStyle: config.textStyle)])
        )
        if let isExpanded = config.isExpanded {
            buttonConfig.image = .symbol(isExpanded ? .chevronUp : .chevronForward)
            buttonConfig.preferredSymbolConfigurationForImage = .init(scale: .small)
            buttonConfig.imagePlacement = .trailing
        }
        buttonConfig.imagePadding = 4
        buttonConfig.showsActivityIndicator = config.showsActivityIndicator
        button.configuration = buttonConfig
        button.isEnabled = config.isEnabled

        NSLayoutConstraint.deactivate([leadingConstraint, centerConstraint, trailingConstraint])
        switch config.alignment {
        case .leading:
            leadingConstraint.isActive = true
        case .center:
            centerConstraint.isActive = true
        case .trailing:
            trailingConstraint.isActive = true
        }

        if #available(iOS 18.0, *) {
            if let isExpanded = config.isExpanded {
                button.accessibilityExpandedStatus = isExpanded ? .expanded : .collapsed
            } else {
                button.accessibilityExpandedStatus = .unsupported
            }
        }
    }
}
