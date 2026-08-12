//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

private typealias Formatter = DatabaseCleanupFormatter

final class DatabaseCleanupSizeCell: UICollectionViewListCell {
    private let sizeLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .title1).withWeight(.bold)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 1
        return label
    }()

    private let compressedSizeLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .callout)
        label.textColor = .secondaryLabel
        label.adjustsFontForContentSizeCategory = true
        return label
    }()

    private let barView = DatabaseCleanupBarView()
    private let legendStack = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    func configure(inventory: DatabaseInventory, compressedByteCount: Int) {
        sizeLabel.text = Formatter.size(byteCount: inventory.totalUncompressedByteCount)
        sizeLabel.accessibilityValue = sizeLabel.text
        sizeLabel.accessibilityLabel = LString.databaseCleanupUncompressedDataSize
        compressedSizeLabel.text = String.localizedStringWithFormat(
            LString.databaseCleanupCompressedTemplate,
            Formatter.size(byteCount: compressedByteCount)
        )

        let visibleItems = inventory.sorted()
        let legendColors = Formatter.LegendColors(sortedContentTypes: visibleItems.map(\.contentType))
        barView.segments = visibleItems.map {
            DatabaseCleanupBarView.Segment(
                byteCount: $0.byteCount,
                color: legendColors.get(for: $0.contentType)
            )
        }
        legendStack.arrangedSubviews.forEach {
            legendStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        for rowStart in stride(from: 0, to: visibleItems.count, by: 2) {
            let row = UIStackView()
            row.axis = .horizontal
            row.spacing = 12
            row.distribution = .fillEqually
            let leftItem = visibleItems[rowStart]
            row.addArrangedSubview(makeLegendItem(leftItem.contentType, colors: legendColors))
            if rowStart + 1 < visibleItems.count {
                let rightItem = visibleItems[rowStart + 1]
                row.addArrangedSubview(makeLegendItem(rightItem.contentType, colors: legendColors))
            } else {
                row.addArrangedSubview(UIView())
            }
            legendStack.addArrangedSubview(row)
        }
    }

    private func setup() {
        legendStack.axis = .vertical
        legendStack.spacing = 6

        let stack = UIStackView(arrangedSubviews: [
            sizeLabel,
            compressedSizeLabel,
            barView,
            legendStack,
        ])
        stack.axis = .vertical
        stack.spacing = 8
        stack.setCustomSpacing(12, after: compressedSizeLabel)
        stack.setCustomSpacing(12, after: barView)
        contentView.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -16),
            barView.heightAnchor.constraint(equalToConstant: 24),
        ])
    }

    private func makeLegendItem(
        _ contentType: DatabaseInventory.ContentType,
        colors: Formatter.LegendColors
    ) -> UIView {
        let marker = UIView()
        marker.backgroundColor = colors.get(for: contentType)
        marker.layer.cornerRadius = 3
        marker.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            marker.widthAnchor.constraint(equalToConstant: 12),
            marker.heightAnchor.constraint(equalToConstant: 12),
        ])

        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.text = contentType.title
        label.isAccessibilityElement = false

        let stack = UIStackView(arrangedSubviews: [marker, label])
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 8
        return stack
    }
}

private final class DatabaseCleanupBarView: UIView {
    struct Segment {
        let byteCount: Int
        let color: UIColor
    }

    var segments: [Segment] = [] {
        didSet {
            setNeedsDisplay()
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        clipsToBounds = true
        isAccessibilityElement = false
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    override func layoutSubviews() {
        layer.cornerRadius = frame.height / 2
        super.layoutSubviews()
    }

    override func draw(_ rect: CGRect) {
        super.draw(rect)
        let total = segments.reduce(0) { $0 + $1.byteCount }
        guard total > 0,
              let context = UIGraphicsGetCurrentContext()
        else { return }

        let minWidth: CGFloat = 5
        let gap: CGFloat = 1
        let scalableWidth = rect.width - (minWidth + gap) * CGFloat(segments.count)
        var x = CGFloat.zero
        for segment in segments {
            let width = minWidth + scalableWidth * CGFloat(segment.byteCount) / CGFloat(total)
            context.setFillColor(segment.color.cgColor)
            context.fill(CGRect(x: x, y: 0, width: width, height: rect.height))
            x += width + gap
        }
    }
}
