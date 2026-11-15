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

        init(title: String, minimumHeight: CGFloat, progress: ProgressEx?) {
            self.minimumHeight = minimumHeight
            self.progress = progress
            super.init(title: title, isEnabled: true)
        }
    }

    private let progressOverlay = ProgressOverlay()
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

    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    static func makeRegistration()
        -> UICollectionView.CellRegistration<ProgressCell, Config>
    {
        .init { cell, _, config in
            cell.minimumHeightConstraint.constant = config.minimumHeight
            cell.progressOverlay.title = config.title
            if let progress = config.progress {
                cell.update(with: progress)
            } else {
                cell.progressOverlay.isAnimating = true
            }
        }
    }

    func update(with progress: ProgressEx) {
        progressOverlay.update(with: progress)
    }
}
