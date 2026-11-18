//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import UIKit

final class AboutTitleCell: UICollectionViewListCell {
    struct Config: Hashable {
        let appName: String
        let version: String
        let copyright: String
    }

    private let appNameLabel = UILabel()
    private let versionLabel = UILabel()
    private let copyrightLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    static func makeRegistration()
        -> UICollectionView.CellRegistration<AboutTitleCell, Config>
    {
        .init { cell, _, config in
            cell.configure(with: config)
        }
    }

    private func setupView() {
        automaticallyUpdatesBackgroundConfiguration = false
        backgroundConfiguration = .clear()
        contentView.backgroundColor = .clear
        isAccessibilityElement = true
        accessibilityTraits = .staticText

        setup(appNameLabel, textStyle: .title1, color: .primaryText)
        setup(versionLabel, textStyle: .body, color: .primaryText)
        setup(copyrightLabel, textStyle: .caption1, color: .auxiliaryText)

        let stack = UIStackView(arrangedSubviews: [appNameLabel, versionLabel, copyrightLabel])
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = 2
        contentView.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        let margins = contentView.layoutMarginsGuide
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: margins.topAnchor),
            stack.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: margins.bottomAnchor),
        ])
    }

    private func setup(_ label: UILabel, textStyle: UIFont.TextStyle, color: UIColor) {
        label.font = .preferredFont(forTextStyle: textStyle)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = color
        label.textAlignment = .center
        label.numberOfLines = 0
    }

    private func configure(with config: Config) {
        appNameLabel.text = config.appName
        versionLabel.text = config.version
        copyrightLabel.text = config.copyright
        accessibilityLabel = [config.appName, config.version, config.copyright]
            .joined(separator: ", ")
    }
}
