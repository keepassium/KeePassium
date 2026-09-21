//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation
import UIKit

final class OnboardingStepVC: UIViewController {
    private let step: OnboardingStep

    private let imageView = UIImageView()
    private let messageLabel = UILabel()
    private let scrollView = UIScrollView()
    private let buttonsStackView = UIStackView()
    private let buttonsBorderView = UIView()
    private var imgHeightConstraint: NSLayoutConstraint?

    private var illustrationHeight: CGFloat {
        traitCollection.verticalSizeClass == .compact ? 80 : 100
    }

    init(step: OnboardingStep) {
        self.step = step
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        view = UIView()
        configureViews()
        configureLayout()
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        step.actions
            .filter { !$0.attributes.contains(.hidden) }
            .forEach {
                buttonsStackView.addArrangedSubview(createButton(forAction: $0, primary: true))
            }
        if step.canSkip,
           let skipAction = step.skipAction
        {
            buttonsStackView.addArrangedSubview(createButton(forAction: skipAction, primary: false))
        }

        messageLabel.attributedText = makeAttributedText(title: step.title, text: step.text)
        messageLabel.accessibilityLabel = [step.title, step.text]
            .compactMap { $0 }
            .joined(separator: ". ")
        imageView.image = step.illustration
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UIAccessibility.post(notification: .screenChanged, argument: messageLabel)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        refreshButtonsBackground()
    }

    private func configureViews() {
        registerForTraitChanges([
            UITraitHorizontalSizeClass.self,
            UITraitVerticalSizeClass.self,
        ]) { (self: Self, _) in
            self.imgHeightConstraint?.constant = self.illustrationHeight
        }

        imageView.contentMode = .scaleAspectFit
        imageView.tintColor = .tintColor

        messageLabel.numberOfLines = 0
        messageLabel.adjustsFontForContentSizeCategory = true

        buttonsBorderView.backgroundColor = .opaqueSeparator

        buttonsStackView.axis = .vertical
        buttonsStackView.spacing = 8

        [
            scrollView,
            buttonsBorderView,
            buttonsStackView,
            imageView,
            messageLabel,
        ].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
        }

        view.addSubview(scrollView)
        view.addSubview(buttonsBorderView)
        view.addSubview(buttonsStackView)
        scrollView.addSubview(imageView)
        scrollView.addSubview(messageLabel)
    }

    private func configureLayout() {
        let imgHeightConstraint = imageView.heightAnchor.constraint(
            equalToConstant: illustrationHeight
        )
        self.imgHeightConstraint = imgHeightConstraint

        let safeArea = view.safeAreaLayoutGuide
        let scrollContent = scrollView.contentLayoutGuide
        let imagePositioningGuide = UILayoutGuide()
        view.addLayoutGuide(imagePositioningGuide)
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: safeArea.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor),

            imageView.widthAnchor.constraint(equalTo: messageLabel.widthAnchor),
            imageView.centerXAnchor.constraint(equalTo: messageLabel.centerXAnchor),
            imgHeightConstraint,

            imagePositioningGuide.topAnchor.constraint(equalTo: safeArea.topAnchor),
            imagePositioningGuide.bottomAnchor.constraint(equalTo: messageLabel.topAnchor),
            imageView.centerYAnchor
                .constraint(equalTo: imagePositioningGuide.centerYAnchor)
                .setPriority(.defaultLow),

            messageLabel.topAnchor.constraint(greaterThanOrEqualTo: imageView.bottomAnchor, constant: 16),
            messageLabel.bottomAnchor.constraint(equalTo: scrollContent.bottomAnchor),
            messageLabel.centerXAnchor.constraint(equalTo: scrollView.frameLayoutGuide.centerXAnchor),
            messageLabel.leadingAnchor
                .constraint(greaterThanOrEqualTo: scrollContent.leadingAnchor, constant: 16),
            messageLabel.trailingAnchor
                .constraint(lessThanOrEqualTo: scrollContent.trailingAnchor, constant: -16),
            messageLabel.firstBaselineAnchor
                .constraint(equalTo: safeArea.centerYAnchor, constant: -32)
                .setPriority(.defaultHigh),
            messageLabel.widthAnchor.constraint(lessThanOrEqualTo: view.readableContentGuide.widthAnchor),

            buttonsBorderView.topAnchor.constraint(equalTo: scrollView.bottomAnchor),
            buttonsBorderView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            buttonsBorderView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            buttonsBorderView.heightAnchor.constraint(equalToConstant: 1),

            buttonsStackView.topAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: 16),
            buttonsStackView.centerXAnchor.constraint(equalTo: safeArea.centerXAnchor),
            buttonsStackView.leadingAnchor
                .constraint(greaterThanOrEqualTo: safeArea.leadingAnchor, constant: 16),
            buttonsStackView.trailingAnchor
                .constraint(lessThanOrEqualTo: safeArea.trailingAnchor, constant: -16),
            buttonsStackView.widthAnchor.constraint(equalToConstant: 414),
            buttonsStackView.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor, constant: -16),
        ])
    }

    private func createButton(forAction action: UIAction, primary: Bool) -> UIButton {
        var buttonConfig: UIButton.Configuration = primary ? .filled() : .borderless()
        buttonConfig.cornerStyle = .dynamic
        buttonConfig.buttonSize = .large
        buttonConfig.title = action.title
        buttonConfig.titleAlignment = .center
        buttonConfig.titleLineBreakMode = .byWordWrapping
        let button = UIButton(configuration: buttonConfig, primaryAction: action)
        button.role = primary ? .primary : .normal
        return button
    }

    private func makeAttributedText(title: String?, text: String?) -> NSAttributedString {
        let result = NSMutableAttributedString()
        if let title {
            let paragraphStyle = NSMutableParagraphStyle()
            paragraphStyle.alignment = .center
            paragraphStyle.lineBreakMode = .byWordWrapping
            paragraphStyle.lineBreakStrategy = .pushOut
            paragraphStyle.paragraphSpacingBefore = 12.0
            paragraphStyle.paragraphSpacing = 12.0

            let attributedTitle = NSAttributedString(
                string: title + "\n",
                attributes: [
                    .font: UIFont.preferredFont(forTextStyle: .title1),
                    .paragraphStyle: paragraphStyle,
                    .foregroundColor: UIColor.label,
                ]
            )
            result.append(attributedTitle)
        }

        if let text {
            let paragraphStyle = NSMutableParagraphStyle()
            paragraphStyle.alignment = .center
            paragraphStyle.lineBreakMode = .byWordWrapping
            paragraphStyle.lineBreakStrategy = .pushOut
            paragraphStyle.lineHeightMultiple = 1.2
            paragraphStyle.paragraphSpacing = 12.0
            paragraphStyle.paragraphSpacingBefore = 0.0

            let attributedBody = NSAttributedString(
                string: text,
                attributes: [
                    .font: UIFont.preferredFont(forTextStyle: .body),
                    .paragraphStyle: paragraphStyle,
                    .foregroundColor: UIColor.label,
                ]
            )
            result.append(attributedBody)
        }
        return result
    }

    private func refreshButtonsBackground() {
        let isScrollable = scrollView.contentSize.height >= scrollView.bounds.height
        buttonsBorderView.isHidden = !isScrollable
    }
}
