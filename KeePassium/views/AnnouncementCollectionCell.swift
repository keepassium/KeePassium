//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import UIKit

final class AnnouncementCollectionCell: UICollectionViewListCell {
    typealias Appearance = UICollectionLayoutListConfiguration.Appearance

    lazy var announcementView: AnnouncementView = {
        let view = AnnouncementView(frame: .zero)
        return view
    }()

    private lazy var containerView: UIView = {
        guard #available(iOS 26, *) else {
            return UIView()
        }
        let glassEffect = UIGlassEffect()
        let glassView = UIVisualEffectView(effect: glassEffect)
        glassView.cornerConfiguration = .corners(radius: .containerConcentric(minimum: 16))
        self.glassEffect = glassEffect
        return glassView
    }()
    private var glassEffect: UIVisualEffect?

    private var topConstraint: NSLayoutConstraint!
    private var leadingConstraint: NSLayoutConstraint!
    private var trailingConstraint: NSLayoutConstraint!
    private var bottomConstraint: NSLayoutConstraint!

    static func makeRegistration(appearance: Appearance)
        -> UICollectionView.CellRegistration<AnnouncementCollectionCell, AnnouncementItem>
    {
        UICollectionView.CellRegistration<AnnouncementCollectionCell, AnnouncementItem> {
            cell, indexPath, announcement in
            cell.configure(with: announcement, appearance: appearance)
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    override func apply(_ layoutAttributes: UICollectionViewLayoutAttributes) {
        super.apply(layoutAttributes)
        guard let glassView = containerView as? UIVisualEffectView else { return }
        alpha = 1
        announcementView.alpha = layoutAttributes.alpha
        if layoutAttributes.alpha > 0 {
            glassView.effect = glassEffect
        } else {
            glassView.effect = nil
        }
    }

    override func awakeFromNib() {
        super.awakeFromNib()
        setupView()
    }

    private func setupView() {
        automaticallyUpdatesBackgroundConfiguration = false

        let containerContentView = (containerView as? UIVisualEffectView)?.contentView ?? containerView
        containerContentView.addSubview(announcementView)
        announcementView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            announcementView.topAnchor.constraint(equalTo: containerContentView.topAnchor),
            announcementView.bottomAnchor.constraint(equalTo: containerContentView.bottomAnchor),
            announcementView.leadingAnchor.constraint(equalTo: containerContentView.leadingAnchor),
            announcementView.trailingAnchor.constraint(equalTo: containerContentView.trailingAnchor)
        ])

        contentView.addSubview(containerView)
        containerView.translatesAutoresizingMaskIntoConstraints = false
        topConstraint = containerView.topAnchor.constraint(equalTo: contentView.topAnchor)
        bottomConstraint = containerView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        leadingConstraint = containerView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor)
        trailingConstraint = containerView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor)
        NSLayoutConstraint.activate([
            topConstraint,
            bottomConstraint,
            leadingConstraint,
            trailingConstraint
        ])
        separatorLayoutGuide.leadingAnchor.constraint(equalTo: trailingAnchor).activate()
    }

    public func configure(with announcement: AnnouncementItem, appearance: Appearance) {
        var bgConfig = UIBackgroundConfiguration.listPlainCell()
        bgConfig.backgroundInsets = .zero
        bgConfig.backgroundColor = .clear
        topConstraint.constant = 8
        bottomConstraint.constant = -8
        switch appearance {
        case .plain:
            leadingConstraint.constant = 16
            trailingConstraint.constant = -16
        case .insetGrouped:
            leadingConstraint.constant = 0
            trailingConstraint.constant = 0
        case .grouped:
            if ProcessInfo.isRunningOnMac {
                leadingConstraint.constant = 0
                trailingConstraint.constant = 0
            } else {
                leadingConstraint.constant = 16
                trailingConstraint.constant = -16
            }
        case .sidebar:
            leadingConstraint.constant = 0
            trailingConstraint.constant = 0
        case .sidebarPlain:
            leadingConstraint.constant = 0
            trailingConstraint.constant = 0
        @unknown default:
            assertionFailure("Unexpected appearance: \(appearance)")
        }
        self.backgroundConfiguration = bgConfig

        if containerView is UIVisualEffectView {
            announcementView.apply(announcement, backgroundColor: .clear)
        } else {
            announcementView.apply(announcement)
        }
    }
}
