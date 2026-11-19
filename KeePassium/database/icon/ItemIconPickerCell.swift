//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

final class ItemIconPickerCell: UICollectionViewCell {
    typealias Handler = () -> Void

    static let size: CGFloat = 52
    private static let iconSize: CGFloat = 36

    var handler: Handler?

    var iconItem: ItemIconPicker.Item?

    private let imageView = UIImageView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        automaticallyUpdatesBackgroundConfiguration = false
        setupView()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupView() {
        imageView.tintColor = .iconTint
        imageView.preferredSymbolConfiguration = .init(pointSize: UIImage.kpIconMaxSize, weight: .light)
        imageView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(imageView)
        NSLayoutConstraint.activate([
            imageView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            imageView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            imageView.widthAnchor.constraint(equalToConstant: Self.iconSize),
            imageView.heightAnchor.constraint(equalToConstant: Self.iconSize),
        ])
    }

    override func updateConfiguration(using state: UICellConfigurationState) {
        super.updateConfiguration(using: state)
        var bgConfig = UIBackgroundConfiguration.clear()
        bgConfig.cornerRadius = 8
        bgConfig.backgroundColor = UIConfigurationColorTransformer.selectionAware(state).transform(.clear)
        if state.isSelected {
            bgConfig.strokeColor = .actionTint
            bgConfig.strokeWidth = 1
        }
        backgroundConfiguration = bgConfig
    }

    func pulse() {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        let originalZPosition = layer.zPosition
        layer.zPosition = originalZPosition + 1
        UIView.animateKeyframes(
            withDuration: 0.6,
            delay: 0,
            options: [.allowUserInteraction],
            animations: {
                UIView.addKeyframe(withRelativeStartTime: 0, relativeDuration: 0.3) {
                    self.transform = CGAffineTransform(scaleX: 2.0, y: 2.0)
                }
                UIView.addKeyframe(withRelativeStartTime: 0.3, relativeDuration: 0.7) {
                    self.transform = .identity
                }
            },
            completion: { _ in
                self.layer.zPosition = originalZPosition
            }
        )
    }

    func setIcon(_ icon: UIImage?) {
        if let iconSize = icon?.size,
           iconSize.width > Self.iconSize || iconSize.height > Self.iconSize
        {
            imageView.contentMode = .scaleAspectFit
        } else {
            imageView.contentMode = .center
        }
        imageView.image = icon
    }
}

extension ItemIconPickerCell: InteractiveCell {
    override var keyCommands: [UIKeyCommand]? {[
        UIKeyCommand(input: "\r", modifierFlags: [], action: #selector(didPressPrimaryAction)),
        UIKeyCommand(input: " ", modifierFlags: [], action: #selector(didPressPrimaryAction)),
    ]}

    @objc private func didPressPrimaryAction(_ sender: Any) {
        Watchdog.shared.restart()
        performPrimaryAction()
    }

    func performPrimaryAction() {
        handler?()
    }

    var canBeHighlighted: Bool {
        true
    }
}
