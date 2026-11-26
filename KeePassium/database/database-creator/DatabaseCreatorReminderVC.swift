//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

final class DatabaseCreatorReminderVC: UIViewController {
    protocol Delegate: AnyObject {
        func didPressContinue(in viewController: DatabaseCreatorReminderVC)
    }

    weak var delegate: Delegate?

    private let titleLabel = UILabel()
    private let imageView = UIImageView()
    private let messageLabel = UILabel()
    private let contentStackView = UIStackView()
    private let scrollView = UIScrollView()
    private lazy var continueButton = makeContinueButton()
    private var imgHeightConstraint: NSLayoutConstraint?
    private var scrollContentMinHeightConstraint: NSLayoutConstraint?

    private var illustrationHeight: CGFloat {
        traitCollection.verticalSizeClass == .compact ? 80 : 100
    }

    override func loadView() {
        view = UIView()
        view.backgroundColor = .systemBackground
        configureViews()
        configureLayout()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.hidesBackButton = true

        titleLabel.text = LString.titleRememberYourPassword
        if #available(iOS 18.0, *) {
            imageView.image = .symbol(.key2OnRing)
        } else {
            imageView.image = .symbol(.key)
        }
        messageLabel.attributedText = makeAttributedMessage(LString.warningRememberYourPassword)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UIAccessibility.post(notification: .screenChanged, argument: titleLabel)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        refreshScrollInsets()
    }

    private func configureViews() {
        registerForTraitChanges([
            UITraitHorizontalSizeClass.self,
            UITraitVerticalSizeClass.self,
        ]) { (self: Self, _) in
            self.imgHeightConstraint?.constant = self.illustrationHeight
        }

        titleLabel.font = .preferredFont(forTextStyle: .largeTitle)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 0
        titleLabel.textAlignment = .center
        titleLabel.accessibilityTraits.insert(.header)

        imageView.contentMode = .scaleAspectFit
        imageView.tintColor = .tintColor
        imageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(weight: .light)
        imageView.isAccessibilityElement = false

        messageLabel.numberOfLines = 0
        messageLabel.adjustsFontForContentSizeCategory = true

        contentStackView.axis = .vertical
        contentStackView.alignment = .fill
        contentStackView.spacing = 16
        contentStackView.addArrangedSubview(imageView)
        contentStackView.addArrangedSubview(titleLabel)
        contentStackView.addArrangedSubview(messageLabel)

        [
            scrollView,
            continueButton,
            contentStackView,
        ].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
        }

        view.addSubview(scrollView)
        view.addSubview(continueButton)
        scrollView.addSubview(contentStackView)
    }

    private func configureLayout() {
        let imgHeightConstraint = imageView.heightAnchor.constraint(
            equalToConstant: illustrationHeight
        )
        self.imgHeightConstraint = imgHeightConstraint

        let scrollContent = scrollView.contentLayoutGuide
        let scrollFrame = scrollView.frameLayoutGuide
        let scrollContentMinHeightConstraint = scrollContent.heightAnchor
            .constraint(greaterThanOrEqualTo: scrollFrame.heightAnchor)
        self.scrollContentMinHeightConstraint = scrollContentMinHeightConstraint

        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            scrollContentMinHeightConstraint,
            scrollContent.heightAnchor
                .constraint(equalToConstant: 0)
                .setPriority(.defaultLow),
            contentStackView.centerYAnchor.constraint(equalTo: scrollContent.centerYAnchor),
            contentStackView.topAnchor.constraint(greaterThanOrEqualTo: scrollContent.topAnchor, constant: 16),
            contentStackView.bottomAnchor
                .constraint(lessThanOrEqualTo: scrollContent.bottomAnchor, constant: -16),

            scrollContent.widthAnchor.constraint(equalTo: scrollFrame.widthAnchor),
            contentStackView.centerXAnchor.constraint(equalTo: safeArea.centerXAnchor),
            contentStackView.leadingAnchor
                .constraint(greaterThanOrEqualTo: safeArea.leadingAnchor, constant: 32),
            contentStackView.trailingAnchor
                .constraint(lessThanOrEqualTo: safeArea.trailingAnchor, constant: -32),
            contentStackView.widthAnchor
                .constraint(lessThanOrEqualToConstant: DatabaseKeyInputLayout.maxContentWidth),
            imgHeightConstraint,

            continueButton.centerXAnchor.constraint(equalTo: safeArea.centerXAnchor),
            continueButton.leadingAnchor
                .constraint(greaterThanOrEqualTo: safeArea.leadingAnchor, constant: 16),
            continueButton.trailingAnchor
                .constraint(lessThanOrEqualTo: safeArea.trailingAnchor, constant: -16),
            continueButton.widthAnchor
                .constraint(equalToConstant: DatabaseKeyInputLayout.maxContentWidth)
                .setPriority(.defaultHigh),
            continueButton.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor, constant: -16),
        ])
    }

    private func makeContinueButton() -> UIButton {
        var buttonConfig = UIButton.Configuration.filled()
        buttonConfig.cornerStyle = .dynamic
        buttonConfig.buttonSize = .large
        buttonConfig.title = LString.actionGotIt
        buttonConfig.titleAlignment = .center
        buttonConfig.titleLineBreakMode = .byWordWrapping
        let action = UIAction { [weak self] _ in
            guard let self else { return }
            delegate?.didPressContinue(in: self)
        }
        let button = UIButton(configuration: buttonConfig, primaryAction: action)
        button.role = .primary
        return button
    }

    private func makeAttributedMessage(_ text: String) -> NSAttributedString {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center
        paragraphStyle.lineBreakMode = .byWordWrapping
        paragraphStyle.lineBreakStrategy = .pushOut
        paragraphStyle.lineHeightMultiple = 1.2
        return NSAttributedString(
            string: text,
            attributes: [
                .font: UIFont.preferredFont(forTextStyle: .body),
                .paragraphStyle: paragraphStyle,
                .foregroundColor: UIColor.label,
            ]
        )
    }

    private func refreshScrollInsets() {
        let bottomInset = view.bounds.maxY - continueButton.frame.minY - view.safeAreaInsets.bottom
        if scrollView.contentInset.bottom != bottomInset {
            scrollView.contentInset.bottom = bottomInset
            scrollView.verticalScrollIndicatorInsets.bottom = bottomInset
        }

        let adjustedInsets = scrollView.adjustedContentInset
        let minHeightOffset = -(adjustedInsets.top + adjustedInsets.bottom)
        if scrollContentMinHeightConstraint?.constant != minHeightOffset {
            scrollContentMinHeightConstraint?.constant = minHeightOffset
        }
    }
}
