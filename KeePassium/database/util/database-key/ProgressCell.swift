//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

final class ProgressCell: UICollectionViewListCell {
    final class Config: ListItemConfig {
        weak var progress: ProgressEx?

        let minimumHeight: CGFloat

        let isSuccess: Bool

        let successSymbol: SymbolName?

        init(
            title: String,
            minimumHeight: CGFloat,
            progress: ProgressEx?,
            isSuccess: Bool = false,
            successSymbol: SymbolName? = nil
        ) {
            self.minimumHeight = minimumHeight
            self.progress = progress
            self.isSuccess = isSuccess
            self.successSymbol = successSymbol
            super.init(title: title, isEnabled: true)
        }
    }

    private static let successSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 32, weight: .light)

    private let progressOverlay = ProgressOverlay()
    private let successView = UIStackView()
    private let successSymbolView = UIImageView()
    private let successTitleLabel = UILabel()
    private var minimumHeightConstraint: NSLayoutConstraint!

    override init(frame: CGRect) {
        super.init(frame: frame)

        progressOverlay.backgroundColor = .clear
        progressOverlay.isCancellable = false
        progressOverlay.showsCancelButton = false
        progressOverlay.cancelActionHandler = nil
        contentView.addSubview(progressOverlay)
        progressOverlay.translatesAutoresizingMaskIntoConstraints = false
        minimumHeightConstraint = contentView.heightAnchor.constraint(greaterThanOrEqualToConstant: 0)
        let margins = contentView.layoutMarginsGuide
        NSLayoutConstraint.activate([
            minimumHeightConstraint,
            progressOverlay.topAnchor.constraint(equalTo: margins.topAnchor),
            progressOverlay.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            progressOverlay.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            progressOverlay.bottomAnchor.constraint(equalTo: margins.bottomAnchor),
        ])
        setupSuccessView()
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    private func setupSuccessView() {
        successTitleLabel.font = .preferredFont(forTextStyle: .body)
        successTitleLabel.adjustsFontForContentSizeCategory = true
        successTitleLabel.numberOfLines = 1

        successView.addArrangedSubview(successSymbolView)
        successView.addArrangedSubview(successTitleLabel)
        successView.axis = .horizontal
        successView.alignment = .center
        successView.spacing = 8
        successView.isHidden = true
        successView.isAccessibilityElement = true
        successView.accessibilityTraits.insert(.staticText)
        successView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(successView)

        let margins = contentView.layoutMarginsGuide
        NSLayoutConstraint.activate([
            successView.centerXAnchor.constraint(equalTo: margins.centerXAnchor),
            successView.centerYAnchor.constraint(equalTo: margins.centerYAnchor),
            successView.leadingAnchor.constraint(greaterThanOrEqualTo: margins.leadingAnchor),
            successView.topAnchor.constraint(greaterThanOrEqualTo: margins.topAnchor),
        ])
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        successSymbolView.removeAllSymbolEffects(animated: false)
        successSymbolView.image = nil
    }

    static func makeRegistration()
        -> UICollectionView.CellRegistration<ProgressCell, Config>
    {
        .init { cell, _, config in
            cell.configure(with: config)
        }
    }

    private func configure(with config: Config) {
        minimumHeightConstraint.constant = config.minimumHeight
        if config.isSuccess {
            showSuccess(title: config.title, symbol: config.successSymbol)
            return
        }

        progressOverlay.isHidden = false
        successView.isHidden = true
        progressOverlay.title = config.title
        if let progress = config.progress {
            update(with: progress)
        } else {
            progressOverlay.isAnimating = true
        }
    }

    private func showSuccess(title: String, symbol: SymbolName?) {
        let image = UIImage.symbol(symbol)?.applyingSymbolConfiguration(Self.successSymbolConfiguration)
        let isNewImage = image != nil && successSymbolView.image != image
        successSymbolView.image = image
        successSymbolView.isHidden = (image == nil)
        successTitleLabel.text = title
        successView.accessibilityLabel = title

        let wasShowingProgress = !progressOverlay.isHidden
        let switchToSuccess = { [self] in
            progressOverlay.isHidden = true
            successView.isHidden = false
        }
        if wasShowingProgress && !UIAccessibility.isReduceMotionEnabled {
            UIView.transition(
                with: contentView,
                duration: 0.3,
                options: [.transitionCrossDissolve, .allowAnimatedContent],
                animations: switchToSuccess
            )
        } else {
            switchToSuccess()
        }

        if #available(iOS 27, *),
           isNewImage
        {
            successSymbolView.addSymbolEffect(.bounce, options: .nonRepeating)
        }
    }

    func update(with progress: ProgressEx) {
        progressOverlay.update(with: progress)
    }
}
