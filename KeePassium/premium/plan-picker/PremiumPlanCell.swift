//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

final class PremiumPlanCell: SelectableCollectionViewListCell {
    static let cornerRadius: CGFloat = 16

    private static let bodyMargin: CGFloat = 16

    struct Config {
        let title: String
        let priceText: String
        let isOneTime: Bool
        let isExpanded: Bool
        let conditions: [PricingPlanCondition]
        let banner: PremiumBanner?
        let onLearnMore: (() -> Void)?
        let onSelected: () -> Void
    }

    var accessibilityPreferredElementAfterExpansion: Any? { accessibilityElements?.first }
    var accessibilityLearnMoreElement: Any? { bannerView.actionAccessibilityElement }

    static func makeRegistration() -> UICollectionView.CellRegistration<PremiumPlanCell, Config> {
        return UICollectionView.CellRegistration<PremiumPlanCell, Config> { cell, _, config in
            cell.configure(with: config)
        }
    }

    private let headerView = AccessibilityActivatableView()
    private let titleLabel = UILabel(textStyle: .body)
    private let priceLabel = UILabel(textStyle: .body)
    private let bodyContainer = UIView()
    private let conditionsStack = UIStackView()
    private let bannerView = PremiumBannerView()

    private var bodyCollapsedConstraint: NSLayoutConstraint!

    private var config: Config?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()

        focusEffect = nil

        contentView.clipsToBounds = true
        contentView.layer.cornerRadius = Self.cornerRadius
        contentView.layer.cornerCurve = .continuous
        contentView.backgroundColor = .systemBackground

        layer.masksToBounds = false
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowRadius = 5
        layer.shadowOffset = CGSize(width: 0, height: 2)

        if #unavailable(iOS 26.0) {
            layer.cornerRadius = Self.cornerRadius
            layer.cornerCurve = .continuous
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupViews() {
        let headerStack = UIStackView(arrangedSubviews: [titleLabel, priceLabel])
        headerStack.axis = .horizontal
        headerStack.alignment = .center
        headerStack.spacing = 8
        headerStack.isLayoutMarginsRelativeArrangement = true
        headerStack.directionalLayoutMargins = NSDirectionalEdgeInsets(
            top: 12, leading: 16, bottom: 12, trailing: 16)
        priceLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        priceLabel.setContentHuggingPriority(.required, for: .horizontal)
        priceLabel.textAlignment = .right

        headerView.addSubview(headerStack)
        headerStack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            headerStack.topAnchor.constraint(equalTo: headerView.topAnchor),
            headerStack.leadingAnchor.constraint(equalTo: headerView.leadingAnchor),
            headerStack.trailingAnchor.constraint(equalTo: headerView.trailingAnchor),
            headerStack.bottomAnchor.constraint(equalTo: headerView.bottomAnchor),
        ])

        headerView.isAccessibilityElement = true
        headerView.accessibilityTraits = [.button]

        conditionsStack.axis = .vertical
        conditionsStack.spacing = 12
        conditionsStack.clipsToBounds = true

        let bodyStack = UIStackView(arrangedSubviews: [conditionsStack, bannerView])
        bodyStack.axis = .vertical
        bodyStack.spacing = 16
        bodyStack.isLayoutMarginsRelativeArrangement = true
        bodyStack.directionalLayoutMargins = .init(
            top: Self.bodyMargin,
            leading: Self.bodyMargin,
            bottom: Self.bodyMargin,
            trailing: Self.bodyMargin)
        bannerView.actionHandler = { [weak self] in
            self?.config?.onLearnMore?()
        }

        bodyContainer.clipsToBounds = true
        bodyContainer.addSubview(bodyStack)
        bodyStack.translatesAutoresizingMaskIntoConstraints = false
        let bodyBottomConstraint = bodyStack.bottomAnchor.constraint(equalTo: bodyContainer.bottomAnchor)
        bodyBottomConstraint.priority = UILayoutPriority(749)
        NSLayoutConstraint.activate([
            bodyStack.topAnchor.constraint(equalTo: bodyContainer.topAnchor),
            bodyStack.leadingAnchor.constraint(equalTo: bodyContainer.leadingAnchor),
            bodyStack.trailingAnchor.constraint(equalTo: bodyContainer.trailingAnchor),
            bodyBottomConstraint,
        ])

        contentView.addSubview(bodyContainer)
        contentView.addSubview(headerView)
        headerView.translatesAutoresizingMaskIntoConstraints = false
        bodyContainer.translatesAutoresizingMaskIntoConstraints = false
        bodyCollapsedConstraint = bodyContainer.heightAnchor.constraint(equalToConstant: 0)
        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: contentView.topAnchor),
            headerView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            bodyContainer.topAnchor.constraint(equalTo: headerView.bottomAnchor),
            bodyContainer.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            bodyContainer.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            bodyContainer.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
        ])

        isAccessibilityElement = false
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        enforceListCorners()

        layer.shadowPath = UIBezierPath(
            roundedRect: bounds,
            cornerRadius: Self.cornerRadius
        ).cgPath
    }

    override func apply(_ layoutAttributes: UICollectionViewLayoutAttributes) {
        super.apply(layoutAttributes)
        enforceListCorners()
    }

    private func enforceListCorners() {
        layer.masksToBounds = false
        if #unavailable(iOS 26.0) {
            layer.cornerRadius = Self.cornerRadius
        }
    }

    func configure(with config: Config) {
        self.config = config

        titleLabel.text = config.title
        priceLabel.text = config.priceText
        let spokenPriceText: String
        if config.isOneTime {
            spokenPriceText = String.localizedStringWithFormat(
                LString.premiumPriceOnceTemplate,
                config.priceText)
        } else {
            spokenPriceText = config.priceText
        }

        UIView.performWithoutAnimation {
            if config.isExpanded {
                headerView.backgroundColor = .tintColor
                titleLabel.textColor = .white
                priceLabel.textColor = .white
            } else {
                headerView.backgroundColor = .systemBackground
                titleLabel.textColor = .label
                priceLabel.textColor = .secondaryLabel
            }
        }

        bodyCollapsedConstraint.isActive = !config.isExpanded
        if config.isExpanded {
            conditionsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
            config.conditions.forEach {
                conditionsStack.addArrangedSubview(makeConditionRow($0))
            }
            updateBanner(config.banner)
        }

        headerView.accessibilityLabel = "\(config.title), \(spokenPriceText)"
        if config.isExpanded {
            headerView.accessibilityTraits.insert(.selected)
        } else {
            headerView.accessibilityTraits.remove(.selected)
        }
        if #available(iOS 18.0, *) {
            headerView.accessibilityExpandedStatus = config.isExpanded ? .expanded : .collapsed
        }
        headerView.onAccessibilityActivate = { [weak self] in
            self?.config?.onSelected()
            return true
        }

        var orderedAccessibilityElements: [Any] = [headerView]
        if config.isExpanded {
            orderedAccessibilityElements.append(contentsOf: conditionsStack.arrangedSubviews)
            if !bannerView.isHidden {
                orderedAccessibilityElements.append(contentsOf: bannerView.orderedAccessibilityElements)
            }
        }
        accessibilityElements = orderedAccessibilityElements
    }

    private func makeConditionRow(_ condition: PricingPlanCondition) -> UIView {
        let iconView = UIImageView()
        iconView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .body)
        iconView.contentMode = .center

        let iconWidth = UIFontMetrics(forTextStyle: .body)
            .scaledValue(for: 24, compatibleWith: traitCollection)
        iconView.widthAnchor.constraint(equalToConstant: iconWidth).isActive = true
        iconView.isAccessibilityElement = false

        let label = UILabel(textStyle: .body)
        label.text = condition.localizedTitle
        if condition.isIncluded {
            iconView.image = .symbol(.checkmark)
            iconView.tintColor = .tintColor
            label.textColor = .label
        } else {
            iconView.image = .symbol(.xmark)
            iconView.tintColor = .secondaryLabel
            label.textColor = .secondaryLabel
        }

        let row = UIStackView(arrangedSubviews: [iconView, label])
        row.axis = .horizontal
        row.alignment = .firstBaseline
        row.spacing = 12
        row.isAccessibilityElement = true
        row.accessibilityLabel = condition.localizedTitle
        row.accessibilityValue = condition.isIncluded ? nil : LString.premiumConditionNotIncluded
        row.accessibilityTraits = [.staticText]
        return row
    }

    private func updateBanner(_ banner: PremiumBanner?) {
        guard let banner else {
            bannerView.setHiddenIfNecessary(true)
            return
        }
        bannerView.configure(
            symbolName: banner.symbolName,
            text: banner.text,
            actionTitle: banner.actionTitle)
        bannerView.setHiddenIfNecessary(false)
    }

    override func updateConfiguration(using state: UICellConfigurationState) {
        backgroundConfiguration = .clear()

        let borderLayer = contentView.layer
        if state.isFocused {
            borderLayer.borderWidth = 3
            borderLayer.borderColor = UIColor.focusTint.cgColor
        } else if state.isSelected {
            borderLayer.borderWidth = 1
            borderLayer.borderColor = UIColor.selectionTint.cgColor
        } else {
            borderLayer.borderWidth = 0
        }

        let isDarkMode = state.traitCollection.userInterfaceStyle == .dark
        layer.shadowOpacity = isDarkMode ? 0.5 : 0.1
        enforceListCorners()
    }
}

extension PremiumPlanCell: InteractiveCell {
    var canBeHighlighted: Bool { true }

    func performPrimaryAction() {
        config?.onSelected()
    }
}

private final class AccessibilityActivatableView: UIView {
    var onAccessibilityActivate: (() -> Bool)?

    override func accessibilityActivate() -> Bool {
        return onAccessibilityActivate?() ?? super.accessibilityActivate()
    }
}
