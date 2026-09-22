//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

final class AutoFillSetupMessageVC: UIViewController {
    var completionHanlder: (() -> Void)?

    private let bodyLabel = UILabel()
    private let tableView = ContentSizedTableView(frame: .zero, style: .insetGrouped)
    private let button = UIButton(type: .system)

    private var systemAppName: String {
        if #available(iOS 18, *) {
            return LString.titleApplePasswordsApp
        }
        return LString.titleKeychain
    }

    private var systemAutoFillSetupHeader: String {
        if #available(iOS 18, *) {
            return LString.autoFillSetupSectionHeader_iOS18
        }
        return LString.autoFillSetupSectionHeader_iOS17
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        configureNavigation()
        configureViews()
        configureConstraints()
    }

    private func configureNavigation() {
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            systemItem: .close,
            primaryAction: UIAction { [weak self] _ in
                self?.completionHanlder?()
            }
        )
        title = LString.callToActionUncheckKeychain
    }

    private func configureViews() {
        view.backgroundColor = .systemBackground

        bodyLabel.text = String.localizedStringWithFormat(
            LString.uncheckKeychainAutoFillMessageTemplate,
            systemAppName
        )
        bodyLabel.font = .preferredFont(forTextStyle: .body)
        bodyLabel.textColor = .primaryText
        bodyLabel.textAlignment = .center
        bodyLabel.numberOfLines = 0
        bodyLabel.lineBreakStrategy = .pushOut
        bodyLabel.adjustsFontForContentSizeCategory = true

        var buttonConfig = UIButton.Configuration.filled()
        buttonConfig.buttonSize = .large
        buttonConfig.cornerStyle = .dynamic
        buttonConfig.title = LString.actionContinue
        buttonConfig.titleLineBreakMode = .byTruncatingTail
        button.configuration = buttonConfig
        button.addAction(
            UIAction { [weak self] _ in self?.completionHanlder?() },
            for: .touchUpInside
        )

        tableView.register(SwitchCell.self, forCellReuseIdentifier: SwitchCell.reuseIdentifier)
        tableView.dataSource = self
        tableView.delegate = self
        tableView.isUserInteractionEnabled = false
        tableView.isScrollEnabled = false
        tableView.backgroundColor = .systemGroupedBackground
        tableView.layer.borderWidth = 1
        tableView.layer.borderColor = UIColor.separator.cgColor
        tableView.layer.cornerRadius = 10

        [bodyLabel, tableView, button].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }
    }

    private func configureConstraints() {
        let safeArea = view.safeAreaLayoutGuide
        let tableWidthConstraint = tableView.widthAnchor.constraint(
            equalTo: safeArea.widthAnchor,
            constant: -32
        )
        tableWidthConstraint.priority = .defaultLow
        let buttonWidthConstraint = button.widthAnchor.constraint(equalTo: view.widthAnchor)
        buttonWidthConstraint.priority = .defaultLow

        NSLayoutConstraint.activate([
            bodyLabel.topAnchor.constraint(equalTo: safeArea.topAnchor, constant: 16),
            bodyLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            bodyLabel.leadingAnchor.constraint(greaterThanOrEqualTo: safeArea.leadingAnchor, constant: 16),
            bodyLabel.trailingAnchor.constraint(lessThanOrEqualTo: safeArea.trailingAnchor, constant: -16),
            bodyLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 640),

            tableView.topAnchor.constraint(equalTo: bodyLabel.bottomAnchor, constant: 16),
            tableView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            tableView.leadingAnchor.constraint(greaterThanOrEqualTo: safeArea.leadingAnchor, constant: 16),
            tableView.trailingAnchor.constraint(lessThanOrEqualTo: safeArea.trailingAnchor, constant: -16),
            tableWidthConstraint,
            tableView.widthAnchor.constraint(lessThanOrEqualToConstant: 414),

            button.topAnchor.constraint(greaterThanOrEqualTo: tableView.bottomAnchor, constant: 16),
            button.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            button.leadingAnchor.constraint(greaterThanOrEqualTo: safeArea.leadingAnchor, constant: 16),
            button.trailingAnchor.constraint(lessThanOrEqualTo: safeArea.trailingAnchor, constant: -16),
            buttonWidthConstraint,
            button.widthAnchor.constraint(lessThanOrEqualToConstant: 414),
            button.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor, constant: -16)
        ])
    }
}

extension AutoFillSetupMessageVC: UITableViewDataSource, UITableViewDelegate {
    func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return 2
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return systemAutoFillSetupHeader
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView
            .dequeueReusableCell(withIdentifier: SwitchCell.reuseIdentifier, for: indexPath)
            as! SwitchCell
        switch indexPath.row {
        case 0:
            cell.textLabel?.text = systemAppName
            cell.theSwitch.isOn = false
        case 1:
            cell.textLabel?.text = "KeePassium"
            cell.theSwitch.isOn = true
        default:
            fatalError()
        }
        return cell
    }
}

// swiftlint:disable line_length
extension LString {
    public static let titleKeychain = NSLocalizedString(
        "[Generic/Keychain/title]",
        value: "Keychain",
        comment: "Apple Keychain software; is a glossary term."
    )
    public static let titleApplePasswordsApp = NSLocalizedString(
        "[Generic/ApplePasswordsApp/title]",
        value: "Passwords",
        comment: "Name of the Apple Passwords application, see https://support.apple.com/120758"
    )
    public static let callToActionUncheckKeychain = NSLocalizedString(
        "[AutoFill/Setup/UncheckKeychain/callToAction]",
        value: "Uncheck Keychain",
        comment: "Call to action: deselect the `Keychain` option. Keychain is a glossary term."
    )
    public static let uncheckKeychainAutoFillMessageTemplate = NSLocalizedString(
        "[AutoFill/Setup/UncheckKeychain/message]",
        value: "To make KeePassium your default password manager, uncheck \"%@\".",
        comment: "Instruction to deselect another app in the settings [appName: String]"
    )
    public static let autoFillSetupSectionHeader_iOS17 = NSLocalizedString(
        "[AutoFill/Setup/UncheckKeychain/usePasswordsAndPasskeysFrom]",
        value: "Use passwords and passkeys from:",
        comment: "Must match Apple's translation, as found in iOS 17 Settings → Passwords → Password Options. If unsure, leave untranslated."
    )
    public static let autoFillSetupSectionHeader_iOS18 = NSLocalizedString(
        "[AutoFill/Setup/UncheckKeychain/autofillFrom]",
        value: "AutoFill from:",
        comment: "Must match Apple's translation, as found in iOS 18 Settings → General → AutoFill & Passwords. If unsure, leave untranslated."
    )
}
// swiftlint:enable line_length
