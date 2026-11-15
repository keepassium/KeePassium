//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import UIKit

final class PremiumTimelineView: UIView {
    private static let bodyMargin: CGFloat = 16
    private static let cornerRadius: CGFloat = PremiumPlanCell.cornerRadius

    struct Item {
        let title: String
        let description: String
    }

    private var titleLabels = [UILabel]()
    private var titleWidthConstraints = [NSLayoutConstraint]()

    init(header: String, items: [Item]) {
        super.init(frame: .zero)
        setupViews(header: header, items: items)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews(header: String, items: [Item]) {
        let headerLabel = UILabel(header.localizedUppercase, textStyle: .footnote, numberOfLines: 1)
        headerLabel.textColor = .secondaryLabel
        headerLabel.accessibilityTraits.insert(.header)

        let tableStack = UIStackView(arrangedSubviews: [headerLabel])
        tableStack.axis = .vertical
        tableStack.spacing = 8
        tableStack.isLayoutMarginsRelativeArrangement = true
        tableStack.directionalLayoutMargins = .init(
            top: Self.bodyMargin,
            leading: Self.bodyMargin,
            bottom: Self.bodyMargin,
            trailing: Self.bodyMargin
        )

        for (index, item) in items.enumerated() {
            if index > 0 {
                tableStack.addArrangedSubview(makeSeparator())
            }
            tableStack.addArrangedSubview(makeRowView(item))
        }

        titleWidthConstraints = titleLabels.map {
            $0.widthAnchor.constraint(equalToConstant: 0)
        }
        NSLayoutConstraint.activate(titleWidthConstraints)
        updateTitleColumnWidth()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (self: Self, _) in
            self.updateTitleColumnWidth()
        }

        backgroundColor = .quaternarySystemFill
        layer.cornerRadius = Self.cornerRadius
        layer.cornerCurve = .continuous
        layer.borderWidth = 1
        addSubview(tableStack)
        tableStack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            tableStack.topAnchor.constraint(equalTo: topAnchor),
            tableStack.leadingAnchor.constraint(equalTo: leadingAnchor),
            tableStack.trailingAnchor.constraint(equalTo: trailingAnchor),
            tableStack.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])

        borderColor = .separator
    }

    private func updateTitleColumnWidth() {
        let columnWidth = titleLabels
            .map { $0.intrinsicContentSize.width }
            .max() ?? 0
        titleWidthConstraints.forEach {
            $0.constant = ceil(columnWidth)
        }
    }

    private func makeRowView(_ item: Item) -> UIView {
        let valueLabel = UILabel(item.title, textStyle: .callout)
        valueLabel.font = .preferredFont(forTextStyle: .callout).withWeight(.semibold)
        titleLabels.append(valueLabel)

        let textLabel = UILabel(item.description, textStyle: .callout)

        let rowStack = UIStackView(arrangedSubviews: [valueLabel, textLabel])
        rowStack.axis = .horizontal
        rowStack.alignment = .firstBaseline
        rowStack.spacing = 16
        return rowStack
    }

    private func makeSeparator() -> UIView {
        let separator = UIView()
        separator.backgroundColor = .separator
        separator.heightAnchor.constraint(equalToConstant: 0.5).isActive = true
        return separator
    }
}
