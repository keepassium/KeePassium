//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

final class FirstSetupVC: UIViewController {
    protocol Delegate: AnyObject {
        func didPressCancel(in viewController: FirstSetupVC)
        func didPressAddExistingDatabase(in viewController: FirstSetupVC)
        func didPressSkip(in viewController: FirstSetupVC)
    }

    weak var delegate: Delegate?

    private let titleLabel = UILabel()
    private let imageView = UIImageView()
    private let messageLabel = UILabel()
    private let footerLabel = UILabel()
    private lazy var showDetailsButton = makeButton(title: LString.actionShowDetails, primary: false) {
        [weak self] in
        self?.showDetails()
    }
    private let contentStackView = UIStackView()
    private let buttonsStackView = UIStackView()
    private let scrollView = UIScrollView()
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
        navigationController?.setToolbarHidden(true, animated: true)
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            systemItem: .cancel,
            primaryAction: UIAction { [weak self] _ in
                guard let self else { return }
                delegate?.didPressCancel(in: self)
            }
        )

        titleLabel.text = LString.titleAutoFillSetup
        imageView.image = .symbol(.folderBadgePlus)
        messageLabel.attributedText = makeAttributedText(
            LString.autoFillSetupMessage,
            textStyle: .body,
            color: .label,
            alignment: .center
        )
        footerLabel.attributedText = makeAttributedText(
            LString.autoFillSetupFooterMessage,
            textStyle: .body,
            color: .secondaryLabel,
            alignment: .natural
        )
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

        footerLabel.numberOfLines = 0
        footerLabel.adjustsFontForContentSizeCategory = true
        footerLabel.isHidden = true

        contentStackView.axis = .vertical
        contentStackView.alignment = .fill
        contentStackView.spacing = 16
        contentStackView.addArrangedSubview(imageView)
        contentStackView.addArrangedSubview(titleLabel)
        contentStackView.addArrangedSubview(messageLabel)
        contentStackView.addArrangedSubview(showDetailsButton)
        contentStackView.addArrangedSubview(footerLabel)

        let addDatabaseButton = makeButton(title: LString.actionAddDatabase, primary: true) {
            [weak self] in
            guard let self else { return }
            delegate?.didPressAddExistingDatabase(in: self)
        }
        let skipButton = makeButton(title: LString.actionSkip, primary: false) {
            [weak self] in
            guard let self else { return }
            delegate?.didPressSkip(in: self)
        }
        buttonsStackView.axis = .vertical
        buttonsStackView.alignment = .fill
        buttonsStackView.spacing = 8
        buttonsStackView.addArrangedSubview(addDatabaseButton)
        buttonsStackView.addArrangedSubview(skipButton)

        [
            scrollView,
            buttonsStackView,
            contentStackView,
        ].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
        }

        view.addSubview(scrollView)
        view.addSubview(buttonsStackView)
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
            scrollView.bottomAnchor.constraint(equalTo: buttonsStackView.topAnchor, constant: -16),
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

            buttonsStackView.centerXAnchor.constraint(equalTo: safeArea.centerXAnchor),
            buttonsStackView.leadingAnchor
                .constraint(greaterThanOrEqualTo: safeArea.leadingAnchor, constant: 16),
            buttonsStackView.trailingAnchor
                .constraint(lessThanOrEqualTo: safeArea.trailingAnchor, constant: -16),
            buttonsStackView.widthAnchor
                .constraint(equalToConstant: DatabaseKeyInputLayout.maxContentWidth)
                .setPriority(.defaultHigh),
            buttonsStackView.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor, constant: -16),
        ])
    }

    private func showDetails() {
        showDetailsButton.isHidden = true
        UIView.animate(withDuration: 0.3) { [self] in
            footerLabel.isHidden = false
            contentStackView.layoutIfNeeded()
        }
        UIAccessibility.post(notification: .layoutChanged, argument: footerLabel)
    }

    private func makeButton(
        title: String,
        primary: Bool,
        handler: @escaping () -> Void
    ) -> UIButton {
        var buttonConfig: UIButton.Configuration = primary ? .filled() : .plain()
        buttonConfig.cornerStyle = .dynamic
        buttonConfig.buttonSize = .large
        buttonConfig.title = title
        buttonConfig.titleAlignment = .center
        buttonConfig.titleLineBreakMode = .byWordWrapping
        let action = UIAction { _ in handler() }
        let button = UIButton(configuration: buttonConfig, primaryAction: action)
        button.role = primary ? .primary : .normal
        return button
    }

    private func makeAttributedText(
        _ text: String,
        textStyle: UIFont.TextStyle,
        color: UIColor,
        alignment: NSTextAlignment
    ) -> NSAttributedString {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = alignment
        paragraphStyle.lineBreakMode = .byWordWrapping
        paragraphStyle.lineBreakStrategy = .pushOut
        paragraphStyle.lineHeightMultiple = 1.2
        return NSAttributedString(
            string: text,
            attributes: [
                .font: UIFont.preferredFont(forTextStyle: textStyle),
                .paragraphStyle: paragraphStyle,
                .foregroundColor: color,
            ]
        )
    }

    private func refreshScrollInsets() {
        let adjustedInsets = scrollView.adjustedContentInset
        let minHeightOffset = -(adjustedInsets.top + adjustedInsets.bottom)
        if scrollContentMinHeightConstraint?.constant != minHeightOffset {
            scrollContentMinHeightConstraint?.constant = minHeightOffset
        }
    }
}
