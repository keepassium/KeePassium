//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import UIKit

final class BasicTagsCell: UICollectionViewListCell {
    typealias Handler = () -> Void

    private enum Layout {
        static let titleToChipsSpacing: CGFloat = 8
    }

    static func makeRegistration() -> UICollectionView.CellRegistration<BasicTagsCell, Config> {
        return UICollectionView.CellRegistration<BasicTagsCell, Config> { cell, _, itemConfig in
            cell.configure(with: itemConfig)
        }
    }

    private var handler: Handler?
    private var isEnabled = true

    private let titleLabel = UILabel()
    private let chipsView = TagChipsView()
    private var titleOnlyConstraints: [NSLayoutConstraint] = []
    private var titleWithChipsConstraints: [NSLayoutConstraint] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    private func setupView() {
        isAccessibilityElement = true

        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 0
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        chipsView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(titleLabel)
        contentView.addSubview(chipsView)

        let margins = contentView.layoutMarginsGuide
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: margins.topAnchor),
            titleLabel.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
            titleLabel.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
            chipsView.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
            chipsView.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
        ])
        titleOnlyConstraints = [
            titleLabel.bottomAnchor.constraint(equalTo: margins.bottomAnchor),
        ]
        titleWithChipsConstraints = [
            chipsView.topAnchor.constraint(
                equalTo: titleLabel.bottomAnchor,
                constant: Layout.titleToChipsSpacing),
            chipsView.bottomAnchor.constraint(equalTo: margins.bottomAnchor),
        ]

        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) {
            (self: Self, _: UITraitCollection) in
            self.applyStandardVerticalMargins()
        }
    }

    private func applyStandardVerticalMargins() {
        let standardMargins = defaultContentConfiguration().directionalLayoutMargins
        contentView.directionalLayoutMargins.top = standardMargins.top
        contentView.directionalLayoutMargins.bottom = standardMargins.bottom
    }

    func configure(with itemConfig: Config) {
        handler = itemConfig.handler
        isEnabled = itemConfig.isEnabled
        applyStandardVerticalMargins()

        let hasTags = itemConfig.tags.count > 0
        titleLabel.text = itemConfig.title
        chipsView.tags = itemConfig.tags
        chipsView.isHidden = !hasTags
        if hasTags {
            titleLabel.font = .preferredFont(forTextStyle: .callout)
            titleLabel.textColor = .secondaryLabel
            NSLayoutConstraint.deactivate(titleOnlyConstraints)
            NSLayoutConstraint.activate(titleWithChipsConstraints)
        } else {
            titleLabel.font = .preferredFont(forTextStyle: .body)
            titleLabel.textColor = .label
            NSLayoutConstraint.deactivate(titleWithChipsConstraints)
            NSLayoutConstraint.activate(titleOnlyConstraints)
        }
        if !isEnabled {
            titleLabel.textColor = .disabledText
        }

        if itemConfig.handler != nil {
            accessories = [.disclosureIndicator()]
        } else {
            accessories = []
        }

        accessibilityLabel = itemConfig.title
        accessibilityValue = itemConfig.tags.joined(separator: ", ")
        accessibilityTraits = []
        if itemConfig.handler != nil {
            accessibilityTraits.insert(.button)
        }
        if !isEnabled {
            accessibilityTraits.insert(.notEnabled)
        }
        isUserInteractionEnabled = isEnabled
    }
}

extension BasicTagsCell: InteractiveCell {
    override var keyCommands: [UIKeyCommand]? {[
        UIKeyCommand(input: "\r", modifierFlags: [], action: #selector(didPressPrimaryAction)),
        UIKeyCommand(input: " ", modifierFlags: [], action: #selector(didPressPrimaryAction)),
    ]}

    var canBeHighlighted: Bool { isEnabled && handler != nil }

    @objc private func didPressPrimaryAction(_ sender: Any) {
        Watchdog.shared.restart()
        performPrimaryAction()
    }

    func performPrimaryAction() {
        guard isEnabled else { return }
        handler?()
    }
}

extension BasicTagsCell {
    final class Config: ListItemConfig {
        var tags: [String]
        var handler: Handler?

        init(
            title: String,
            tags: [String],
            isEnabled: Bool = true,
            handler: Handler?
        ) {
            self.tags = tags
            self.handler = handler
            super.init(title: title, isEnabled: isEnabled)
        }

        override func isEqual(_ another: ListItemConfig?) -> Bool {
            guard let another = another as? Self else { return false }
            return super.isEqual(another)
                && self.tags == another.tags
        }

        override func hash(into hasher: inout Hasher) {
            super.hash(into: &hasher)
            hasher.combine(tags)
        }
    }
}

extension BasicTagsCell {
    private final class TagChipsView: UIView {
        private enum Layout {
            static let chipSpacing: CGFloat = 4
            static let rowSpacing: CGFloat = 4
        }

        var tags: [String] = [] {
            didSet {
                guard tags != oldValue else { return }
                rebuildChips()
            }
        }

        private var chips: [ChipLabel] = []
        private var reportedHeight: CGFloat = 0

        override init(frame: CGRect) {
            super.init(frame: frame)
            registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) {
                (self: Self, _: UITraitCollection) in
                self.invalidateIntrinsicContentSize()
                self.setNeedsLayout()
            }
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) {
            fatalError("Not implemented")
        }

        private func rebuildChips() {
            chips.forEach { $0.removeFromSuperview() }
            chips = tags.map { ChipLabel(text: $0) }
            chips.forEach { addSubview($0) }
            invalidateIntrinsicContentSize()
            setNeedsLayout()
        }

        override var intrinsicContentSize: CGSize {
            reportedHeight = arrangeChips(width: bounds.width, applyFrames: false)
            return CGSize(width: UIView.noIntrinsicMetric, height: reportedHeight)
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            let height = arrangeChips(width: bounds.width, applyFrames: true)
            if height != reportedHeight {
                invalidateIntrinsicContentSize()
                superview?.invalidateIntrinsicContentSize()
            }
        }

        private func arrangeChips(width: CGFloat, applyFrames: Bool) -> CGFloat {
            let maxWidth = width > 0 ? width : .greatestFiniteMagnitude
            let isRightToLeft = effectiveUserInterfaceLayoutDirection == .rightToLeft
            var x: CGFloat = 0
            var y: CGFloat = 0
            var rowHeight: CGFloat = 0
            for chip in chips {
                var size = chip.intrinsicContentSize
                size.width = min(size.width, maxWidth)
                if x > 0 && x + size.width > maxWidth {
                    x = 0
                    y += rowHeight + Layout.rowSpacing
                    rowHeight = 0
                }
                if applyFrames {
                    var originX = x
                    if isRightToLeft {
                        originX = width - x - size.width
                    }
                    chip.frame = CGRect(origin: CGPoint(x: originX, y: y), size: size)
                }
                x += size.width + Layout.chipSpacing
                rowHeight = max(rowHeight, size.height)
            }
            return y + rowHeight
        }
    }

    private final class ChipLabel: UILabel {
        private let padding = UIEdgeInsets(top: 4, left: 8, bottom: 4, right: 8)

        init(text: String) {
            super.init(frame: .zero)
            self.text = text
            font = .preferredFont(forTextStyle: .callout)
            adjustsFontForContentSizeCategory = true
            textColor = .label
            backgroundColor = .systemFill
            numberOfLines = 1
            lineBreakMode = .byTruncatingTail
            layer.masksToBounds = true
            layer.cornerRadius = 5
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) {
            fatalError("Not implemented")
        }

        override func textRect(forBounds bounds: CGRect, limitedToNumberOfLines numberOfLines: Int) -> CGRect {
            let textBounds = bounds.inset(by: padding)
            let textRect = super.textRect(forBounds: textBounds, limitedToNumberOfLines: numberOfLines)
            let outset = UIEdgeInsets(
                top: -padding.top,
                left: -padding.left,
                bottom: -padding.bottom,
                right: -padding.right
            )
            return textRect.inset(by: outset)
        }

        override func drawText(in rect: CGRect) {
            super.drawText(in: rect.inset(by: padding))
        }
    }
}
