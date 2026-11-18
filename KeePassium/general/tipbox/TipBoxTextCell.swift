//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import UIKit

final class TipBoxTextCell: UICollectionViewListCell {
    struct Config: Hashable {
        let text: String?
        let textStyle: UIFont.TextStyle
        let textColor: UIColor
        let alignment: NSTextAlignment
        var showsSpinner = false
    }

    private let label = UILabel()
    private let spinner = UIActivityIndicatorView(style: .medium)

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    static func makeRegistration() -> UICollectionView.CellRegistration<TipBoxTextCell, Config> {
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

        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        spinner.hidesWhenStopped = true

        let stack = UIStackView(arrangedSubviews: [spinner, label])
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = 8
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

    private func configure(with config: Config) {
        label.attributedText = makeAttributedText(config)
        label.isHidden = (config.text == nil)
        if config.showsSpinner {
            spinner.startAnimating()
        } else {
            spinner.stopAnimating()
        }
        accessibilityLabel = config.text
    }

    private func makeAttributedText(_ config: Config) -> NSAttributedString? {
        guard let text = config.text else {
            return nil
        }
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = config.alignment
        paragraphStyle.lineHeightMultiple = 1.2
        paragraphStyle.paragraphSpacing = 6.0
        paragraphStyle.paragraphSpacingBefore = 6.0
        return NSAttributedString(
            string: text,
            attributes: [
                .font: UIFont.preferredFont(forTextStyle: config.textStyle),
                .foregroundColor: config.textColor,
                .paragraphStyle: paragraphStyle,
            ]
        )
    }
}
