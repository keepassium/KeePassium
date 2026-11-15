//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

extension PricingPlanPickerVC {
    internal func _setupCollectionView() {
        _collectionView = UICollectionView(frame: .zero, collectionViewLayout: makeLayout())
        _collectionView.delegate = self
        _collectionView.backgroundColor = .clear
        _collectionView.alwaysBounceVertical = true
        _collectionView.allowsSelection = true
        _collectionView.allowsFocus = true
        _collectionView.preservesSuperviewLayoutMargins = true

        view.addSubview(_collectionView)
        _collectionView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            _collectionView.topAnchor.constraint(equalTo: view.topAnchor),
            _collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            _collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            _collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    private func makeLayout() -> UICollectionViewLayout {
        return UICollectionViewCompositionalLayout { [weak self] sectionIndex, layoutEnvironment in
            guard let self,
                  let section = _dataSource.sectionIdentifier(for: sectionIndex)
            else {
                return nil
            }

            var config = UICollectionLayoutListConfiguration(appearance: .grouped)
            config.showsSeparators = false
            config.backgroundColor = .clear
            let layoutSection = NSCollectionLayoutSection.list(
                using: config,
                layoutEnvironment: layoutEnvironment)
            layoutSection.contentInsetsReference = .readableContent
            switch section {
            case .hero:
                layoutSection.contentInsets.top = 8
                layoutSection.contentInsets.bottom = 0
            case .benefits:
                layoutSection.contentInsets.top = 0
                layoutSection.contentInsets.bottom = 8
            case .plan:
                layoutSection.contentInsets.top = 8
                layoutSection.contentInsets.bottom = 8
            case .purchase:
                layoutSection.contentInsets.top = 16
                if layoutEnvironment.traitCollection.horizontalSizeClass == .regular {
                    let containerWidth = layoutEnvironment.container.effectiveContentSize.width
                    let hInset = max(0, (containerWidth - 400) / 2)
                    layoutSection.contentInsets.leading = hInset
                    layoutSection.contentInsets.trailing = hInset
                }
                layoutSection.interGroupSpacing = 8
            case .footer:
                layoutSection.contentInsets.top = 16
                layoutSection.contentInsets.bottom = 16
            }
            return layoutSection
        }
    }

    internal func _setupDataSource() {
        let heroRegistration = makeHeroRegistration()
        let benefitRegistration = makeBenefitRegistration()
        let planRegistration = PremiumPlanCell.makeRegistration()
        let linkRegistration = PremiumLinkCell.makeRegistration()
        let ctaRegistration = ButtonCell.makeRegistration()
        let statusRegistration = makeStatusRegistration()
        let footerRegistration = PremiumFooterCell.makeRegistration()

        _dataSource = DataSource(collectionView: _collectionView) {
            [weak self] collectionView, indexPath, item in
            guard let self else { return nil }
            switch item {
            case .hero:
                return collectionView.dequeueConfiguredReusableCell(
                    using: heroRegistration,
                    for: indexPath,
                    item: item)
            case .benefit(let index):
                return collectionView.dequeueConfiguredReusableCell(
                    using: benefitRegistration,
                    for: indexPath,
                    item: PricingPlanBenefit.all[index])
            case .benefitsToggle:
                return collectionView.dequeueConfiguredReusableCell(
                    using: linkRegistration,
                    for: indexPath,
                    item: makeBenefitsToggleConfig())
            case .plan(let productID):
                guard let plan = _plans.first(where: { $0.productID == productID }) else {
                    assertionFailure("Unknown plan in the snapshot")
                    return nil
                }
                return collectionView.dequeueConfiguredReusableCell(
                    using: planRegistration,
                    for: indexPath,
                    item: makePlanConfig(for: plan))
            case .status:
                return collectionView.dequeueConfiguredReusableCell(
                    using: statusRegistration,
                    for: indexPath,
                    item: self._statusText ?? "")
            case .cta:
                return collectionView.dequeueConfiguredReusableCell(
                    using: ctaRegistration,
                    for: indexPath,
                    item: makePrimaryButtonCellConfig())
            case .restore:
                return collectionView.dequeueConfiguredReusableCell(
                    using: linkRegistration,
                    for: indexPath,
                    item: makeRestoreConfig())
            case .footer:
                return collectionView.dequeueConfiguredReusableCell(
                    using: footerRegistration,
                    for: indexPath,
                    item: makeFooterConfig())
            }
        }
    }
}

extension PricingPlanPickerVC {
    private func makeHeroRegistration() -> UICollectionView.CellRegistration<PremiumHeroCell, Item> {
        return UICollectionView.CellRegistration<PremiumHeroCell, Item> { cell, _, _ in
            cell.configure(text: LString.premiumUpgradeSubtitle)
        }
    }

    private func makeBenefitRegistration()
        -> UICollectionView.CellRegistration<UICollectionViewListCell, PricingPlanBenefit>
    {
        return UICollectionView.CellRegistration<UICollectionViewListCell, PricingPlanBenefit> {
            cell, _, benefit in
            cell.contentConfiguration = UIListContentConfiguration.premiumFeatureRow(
                symbolName: benefit.symbolName,
                title: benefit.title,
                description: benefit.description)
            cell.backgroundConfiguration = .clear()
        }
    }

    private func makeStatusRegistration()
        -> UICollectionView.CellRegistration<UICollectionViewListCell, String>
    {
        return UICollectionView.CellRegistration<UICollectionViewListCell, String> { cell, _, text in
            var content = UIListContentConfiguration.cell()
            content.text = text
            content.textProperties.font = .preferredFont(forTextStyle: .body)
            content.textProperties.color = .secondaryLabel
            content.textProperties.alignment = .center
            cell.contentConfiguration = content
            cell.backgroundConfiguration = .clear()
        }
    }
}

private final class PremiumHeroCell: UICollectionViewCell {
    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.textAlignment = .natural
        label.numberOfLines = 0
        return label
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundConfiguration = .clear()
        contentView.addSubview(subtitleLabel)
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            subtitleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8),
            subtitleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            subtitleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            subtitleLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -8),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(text: String) {
        subtitleLabel.text = text
    }
}

extension PricingPlanPickerVC {
    private func makeBenefitsToggleConfig() -> PremiumLinkCell.Config {
        return PremiumLinkCell.Config(
            title: LString.premiumAllPremiumFeatures,
            textStyle: .callout,
            isExpanded: _areBenefitsExpanded,
            alignment: .trailing,
            isEnabled: true,
            onPress: { [weak self] in
                guard let self else { return }
                _areBenefitsExpanded.toggle()
                _applySnapshot(animated: true)
            }
        )
    }

    private func makePlanConfig(for plan: PricingPlan) -> PremiumPlanCell.Config {
        let banner = _getBanner(forPlan: plan)
        var learnMoreHandler: (() -> Void)?
        if let banner {
            learnMoreHandler = { [weak self] in
                self?._didPressLearnMore(banner: banner)
            }
        }
        return PremiumPlanCell.Config(
            title: plan.title,
            priceText: plan.localizedPriceWithPeriod ?? plan.localizedPrice,
            isOneTime: plan.planKind != .subscription,
            isExpanded: plan.productID == _selectedPlanID,
            conditions: plan.conditions,
            banner: banner,
            onLearnMore: learnMoreHandler,
            onSelected: { [weak self] in
                guard let productID = plan.productID else { return }
                self?._setSelectedPlan(productID: productID, animated: true)
            }
        )
    }

    private func makePrimaryButtonCellConfig() -> ButtonCell.Config {
        let plan = _selectedPlan
        return ButtonCell.Config(
            title: plan?.callToAction ?? LString.premiumCallToActionUpgradeNow,
            subtitle: plan?.ctaSubtitle,
            style: .borderedProminent,
            role: .primary,
            isEnabled: _isPurchaseEnabled && plan != nil,
            showsActivityIndicator: _status == .purchasing,
            handler: { [weak self] in
                self?._didPressBuy()
            }
        )
    }

    private func makeRestoreConfig() -> PremiumLinkCell.Config {
        return PremiumLinkCell.Config(
            title: LString.premiumAlreadyPurchased,
            textStyle: .body,
            isExpanded: nil,
            alignment: .center,
            isEnabled: _isPurchaseEnabled,
            showsActivityIndicator: _status == .restoringPurchases,
            onPress: { [weak self] in
                self?._didPressRestorePurchases()
            }
        )
    }

    private func makeFooterConfig() -> PremiumFooterCell.Config {
        return PremiumFooterCell.Config(
            text: _selectedPlan?.smallPrint,
            onTermsTap: { [weak self] in
                self?._didPressTerms()
            },
            onPrivacyPolicyTap: { [weak self] in
                self?._didPressPrivacyPolicy()
            }
        )
    }
}
