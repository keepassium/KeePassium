//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

final class TipBoxButtonsCell: UICollectionViewListCell {
    typealias Handler = (_ index: Int) -> Void

    struct Config: Hashable {
        let titles: [String]
        let isEnabled: Bool
        let handler: Handler

        static func == (lhs: Config, rhs: Config) -> Bool {
            return lhs.titles == rhs.titles && lhs.isEnabled == rhs.isEnabled
        }

        func hash(into hasher: inout Hasher) {
            hasher.combine(titles)
            hasher.combine(isEnabled)
        }
    }

    private let stackView = UIStackView()
    private var handler: Handler?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    static func makeRegistration() -> UICollectionView.CellRegistration<TipBoxButtonsCell, Config> {
        .init { cell, _, config in
            cell.configure(with: config)
        }
    }

    private func setupView() {
        automaticallyUpdatesBackgroundConfiguration = false
        backgroundConfiguration = .clear()
        contentView.backgroundColor = .clear
        directionalLayoutMargins = NSDirectionalEdgeInsets(top: 24, leading: 8, bottom: 24, trailing: 8)

        stackView.axis = .horizontal
        stackView.distribution = .fillEqually
        stackView.spacing = 16
        contentView.addSubview(stackView)
        stackView.translatesAutoresizingMaskIntoConstraints = false
        let margins = contentView.layoutMarginsGuide
        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: margins.topAnchor),
            stackView.bottomAnchor.constraint(equalTo: margins.bottomAnchor),
            stackView.centerXAnchor.constraint(equalTo: margins.centerXAnchor),
            stackView.leadingAnchor.constraint(greaterThanOrEqualTo: margins.leadingAnchor),
        ])
    }

    private func configure(with config: Config) {
        handler = config.handler
        stackView.arrangedSubviews.forEach {
            stackView.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        for (index, title) in config.titles.enumerated() {
            let button = makeButton(title: title, index: index)
            button.isEnabled = config.isEnabled
            stackView.addArrangedSubview(button)
        }
    }

    private func makeButton(title: String, index: Int) -> UIButton {
        var buttonConfig = UIButton.Configuration.filled()
        buttonConfig.title = title
        buttonConfig.titleLineBreakMode = .byWordWrapping
        buttonConfig.titlePadding = 8
        buttonConfig.cornerStyle = .dynamic
        let button = UIButton(configuration: buttonConfig)
        button.addAction(
            UIAction { [weak self] _ in
                Watchdog.shared.restart()
                self?.handler?(index)
            },
            for: .primaryActionTriggered
        )
        return button
    }
}
