//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

class TextViewCollectionCell: UICollectionViewListCell, TextViewCollectionCellRegistering {
    private var itemConfig: Config?
    private var textView: ValidatingTextView!
    private var titleLabel: UILabel!
    private var titleRow: UIStackView!

    var _textViewHeight: CGFloat { 100 }

    var _textFont: UIFont { .preferredFont(forTextStyle: .body) }

    func _makeTextView() -> ValidatingTextView {
        return ValidatingTextView(frame: .zero, textContainer: nil)
    }

    func _makeTitleAccessoryView() -> UIView? {
        return nil
    }

    func _makeFooterView() -> UIView? {
        return nil
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupSubviews()
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    var inputID: String? {
        itemConfig?.inputID
    }

    func focusTextView() {
        textView.becomeFirstResponder()
    }

    func _setText(_ text: String) {
        textView.text = text
        textView.onTextChanged()
    }

    private func setupSubviews() {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = 8
        contentView.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.trailingAnchor),
            stack.topAnchor.constraint(equalTo: contentView.layoutMarginsGuide.topAnchor),
            stack.bottomAnchor.constraint(equalTo: contentView.layoutMarginsGuide.bottomAnchor),
        ])
        updateVerticalMargins()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (self: Self, _) in
            self.updateVerticalMargins()
        }

        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .callout)
        label.textColor = .secondaryLabel
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        titleLabel = label

        let row = UIStackView(arrangedSubviews: [label])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 8
        if let accessoryView = _makeTitleAccessoryView() {
            accessoryView.setContentHuggingPriority(.required, for: .horizontal)
            accessoryView.setContentCompressionResistancePriority(.required, for: .horizontal)
            row.addArrangedSubview(accessoryView)
        }
        stack.addArrangedSubview(row)
        titleRow = row

        let view = _makeTextView()
        view.font = _textFont
        view.textColor = .label
        view.adjustsFontForContentSizeCategory = true
        view.backgroundColor = .clear
        view.validBackgroundColor = .clear
        view.borderWidth = 0
        view.cornerRadius = 0
        view.focusEffect = nil
        view.textContainerInset = .zero
        view.textContainer.lineFragmentPadding = 0
        view.validityDelegate = self
        view.heightAnchor.constraint(equalToConstant: _textViewHeight).isActive = true
        stack.addArrangedSubview(view)
        textView = view

        if let footerView = _makeFooterView() {
            stack.addArrangedSubview(footerView)
        }
    }

    private func updateVerticalMargins() {
        let standardMargins = defaultContentConfiguration().directionalLayoutMargins
        contentView.directionalLayoutMargins.top = standardMargins.top
        contentView.directionalLayoutMargins.bottom = standardMargins.bottom
    }

    func configure(with itemConfig: Config) {
        self.itemConfig = itemConfig

        titleLabel.text = itemConfig.title
        titleRow.isHidden = itemConfig.title.isEmpty && titleRow.arrangedSubviews.count == 1

        textView.text = itemConfig.text
        textView.smartQuotesType = itemConfig.smartQuotesType
        textView.isEditable = itemConfig.isEnabled
        if let accessibilityLabel = itemConfig.accessibilityLabel {
            textView.accessibilityLabel = accessibilityLabel
            titleLabel.isAccessibilityElement = true
        } else {
            textView.accessibilityLabel = itemConfig.title
            titleLabel.isAccessibilityElement = false
        }

        isUserInteractionEnabled = itemConfig.isEnabled
        if itemConfig.isEnabled {
            accessibilityTraits.remove(.notEnabled)
        } else {
            accessibilityTraits.insert(.notEnabled)
        }
    }
}

extension TextViewCollectionCell: InteractiveCell {
    override var keyCommands: [UIKeyCommand]? {
        if textView.isFirstResponder {
            return nil
        }
        return [UIKeyCommand(input: "\r", modifierFlags: [], action: #selector(didPressPrimaryAction))]
    }

    var canBeHighlighted: Bool { false }

    @objc private func didPressPrimaryAction(_ sender: Any) {
        Watchdog.shared.restart()
        performPrimaryAction()
    }

    func performPrimaryAction() {
        focusTextView()
    }
}

extension TextViewCollectionCell: ValidatingTextViewDelegate {
    func validatingTextView(_ sender: ValidatingTextView, textDidChange text: String) {
        itemConfig?.text = text
        itemConfig?.textDidChange?(text)
    }
}

extension TextViewCollectionCell {
    final class Config: ListItemConfig {
        var inputID: String

        var text: String

        var accessibilityLabel: String?
        var smartQuotesType: UITextSmartQuotesType

        var textDidChange: ((String) -> Void)?

        init(
            title: String,
            text: String,
            accessibilityLabel: String? = nil,
            isEnabled: Bool = true,
            inputID: String,
            smartQuotesType: UITextSmartQuotesType = .default,
            textDidChange: ((String) -> Void)? = nil
        ) {
            self.text = text
            self.accessibilityLabel = accessibilityLabel
            self.inputID = inputID
            self.smartQuotesType = smartQuotesType
            self.textDidChange = textDidChange
            super.init(title: title, isEnabled: isEnabled)
        }

        override func isEqual(_ another: ListItemConfig?) -> Bool {
            guard let another = another as? Self else { return false }
            return super.isEqual(another)
                && self.inputID == another.inputID
                && self.accessibilityLabel == another.accessibilityLabel
                && self.smartQuotesType == another.smartQuotesType
        }

        override func hash(into hasher: inout Hasher) {
            super.hash(into: &hasher)
            hasher.combine(inputID)
            hasher.combine(accessibilityLabel)
            hasher.combine(smartQuotesType)
        }
    }
}

protocol TextViewCollectionCellRegistering: TextViewCollectionCell {}

extension TextViewCollectionCellRegistering {
    static func makeRegistration()
        -> UICollectionView.CellRegistration<Self, TextViewCollectionCell.Config>
    {
        return UICollectionView.CellRegistration<Self, TextViewCollectionCell.Config> {
            cell, _, itemConfig in
            cell.configure(with: itemConfig)
        }
    }
}
