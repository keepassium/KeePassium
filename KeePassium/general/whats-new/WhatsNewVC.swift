//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

struct WhatsNewFeature {
    let symbol: SymbolName
    let title: String
    let subtitle: String
}

final class WhatsNewVC: UIViewController {
    protocol Delegate: AnyObject {
        func didPressContinue(in viewController: WhatsNewVC)
        func didPressShowChangelog(in viewController: WhatsNewVC)
    }

    weak var delegate: Delegate?

    private let features: [WhatsNewFeature]

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let titleLabel = UILabel()
    private let featuresStack = UIStackView()
    private let buttonsStack = UIStackView()

    init(features: [WhatsNewFeature]) {
        self.features = features
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        setupView()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UIAccessibility.post(notification: .screenChanged, argument: titleLabel)
    }

    private func setupView() {
        titleLabel.text = LString.WhatsNew.fullTitle
        titleLabel.font = .preferredFont(forTextStyle: .largeTitle).withWeight(.bold)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 0
        titleLabel.accessibilityTraits.insert(.header)

        featuresStack.axis = .vertical
        featuresStack.spacing = 24
        features.forEach {
            featuresStack.addArrangedSubview(makeFeatureView($0))
        }

        contentStack.axis = .vertical
        contentStack.alignment = .fill
        contentStack.spacing = 48
        contentStack.addArrangedSubview(titleLabel)
        contentStack.addArrangedSubview(featuresStack)

        let changelogButton = makeChangelogButton()

        let continueButton = makeContinueButton()

        buttonsStack.axis = .vertical
        buttonsStack.spacing = 8
        buttonsStack.addArrangedSubview(changelogButton)
        buttonsStack.addArrangedSubview(continueButton)

        [scrollView, contentStack, buttonsStack].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
        }
        scrollView.addSubview(contentStack)
        view.addSubview(scrollView)
        view.addSubview(buttonsStack)

        let columnGuide = UILayoutGuide()
        view.addLayoutGuide(columnGuide)

        let safeArea = view.safeAreaLayoutGuide
        let scrollContent = scrollView.contentLayoutGuide
        NSLayoutConstraint.activate([
            columnGuide.centerXAnchor.constraint(equalTo: safeArea.centerXAnchor),
            columnGuide.widthAnchor.constraint(lessThanOrEqualToConstant: 400),
            columnGuide.leadingAnchor.constraint(greaterThanOrEqualTo: safeArea.leadingAnchor, constant: 16),
            columnGuide.widthAnchor.constraint(equalTo: safeArea.widthAnchor)
                .setPriority(.defaultHigh),

            scrollView.topAnchor.constraint(equalTo: safeArea.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: buttonsStack.topAnchor, constant: -16),

            contentStack.topAnchor.constraint(equalTo: scrollContent.topAnchor, constant: 48),
            contentStack.bottomAnchor.constraint(equalTo: scrollContent.bottomAnchor, constant: -16),
            contentStack.leadingAnchor.constraint(equalTo: columnGuide.leadingAnchor, constant: 12),
            contentStack.trailingAnchor.constraint(equalTo: columnGuide.trailingAnchor, constant: -12),

            buttonsStack.leadingAnchor.constraint(equalTo: columnGuide.leadingAnchor),
            buttonsStack.trailingAnchor.constraint(equalTo: columnGuide.trailingAnchor),
            buttonsStack.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor, constant: -16),
        ])
    }

    private func makeChangelogButton() -> UIButton {
        var config = UIButton.Configuration.plain()
        config.imagePlacement = .trailing
        config.imagePadding = 8
        config.buttonSize = .small
        config.preferredSymbolConfigurationForImage = .init(scale: .small)
        let action = UIAction(title: LString.WhatsNew.titleFullChangelog, image: .symbol(.externalLink)) {
            [weak self] _ in
            guard let self else { return }
            delegate?.didPressShowChangelog(in: self)
        }
        return UIButton(configuration: config, primaryAction: action)
    }

    private func makeContinueButton() -> UIButton {
        var config: UIButton.Configuration
        if #available(iOS 26, *) {
            config = .prominentGlass()
            config.cornerStyle = .capsule
        } else {
            config = .filled()
            config.cornerStyle = .large
        }
        config.buttonSize = .large

        let action = UIAction(title: LString.actionContinue) { [weak self] _ in
            guard let self else { return }
            delegate?.didPressContinue(in: self)
        }
        let button = UIButton(configuration: config, primaryAction: action)
        button.role = .primary
        return button
    }

    private func makeFeatureView(_ feature: WhatsNewFeature) -> UIView {
        let imageView = UIImageView(image: .symbol(feature.symbol))
        imageView.preferredSymbolConfiguration = .init(textStyle: .title1)
        imageView.contentMode = .center
        imageView.maximumContentSizeCategory = .extraExtraLarge
        imageView.setContentHuggingPriority(.required, for: .horizontal)
        imageView.widthAnchor.constraint(equalToConstant: 40).isActive = true

        let titleLabel = UILabel(feature.title, textStyle: .headline)
        let subtitleLabel = UILabel(feature.subtitle, textStyle: .subheadline, color: .secondaryLabel)

        let textStack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        textStack.axis = .vertical
        textStack.spacing = 2

        let featureStack = UIStackView(arrangedSubviews: [imageView, textStack])
        featureStack.axis = .horizontal
        featureStack.alignment = .center
        featureStack.spacing = 16

        featureStack.isAccessibilityElement = true
        featureStack.accessibilityLabel = feature.title
        featureStack.accessibilityValue = feature.subtitle
        return featureStack
    }
}
