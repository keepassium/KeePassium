//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

class TextFieldCollectionCell: UICollectionViewListCell, TextFieldCollectionCellRegistering {
    private var itemConfig: Config?
    private var textField: ValidatingTextField!
    private var titleLabel: UILabel!

    var _trailingOffset: CGFloat  { 0 }

    func _makeTextField() -> ValidatingTextField {
        return ValidatingTextField(frame: .zero)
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

    func focusTextField() {
        textField.becomeFirstResponder()
    }

    private func setupSubviews() {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.alignment = .fill
        stack.spacing = 8
        contentView.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.leadingAnchor),
            stack.trailingAnchor.constraint(
                equalTo: contentView.layoutMarginsGuide.trailingAnchor,
                constant: _trailingOffset
            ),
            stack.topAnchor.constraint(equalTo: contentView.topAnchor),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
        ])
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (self: Self, _) in
            self.updateVerticalMargins()
        }

        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.textColor = .label
        label.isHidden = true
        label.setContentHuggingPriority(.required, for: .horizontal)
        label.setContentCompressionResistancePriority(.required, for: .horizontal)
        label.adjustsFontForContentSizeCategory = true
        stack.addArrangedSubview(label)
        titleLabel = label

        let field = _makeTextField()
        field.font = .preferredFont(forTextStyle: .body)
        field.textColor = .label
        field.autocapitalizationType = .none
        field.autocorrectionType = .no
        field.clearButtonMode = .never
        field.borderWidth = 0
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        field.delegate = self
        field.validityDelegate = self
        field.adjustsFontForContentSizeCategory = true
        field.focusEffect = nil
        stack.addArrangedSubview(field)
        textField = field
        updateVerticalMargins()
    }

    private func updateVerticalMargins() {
        let margins = defaultContentConfiguration().directionalLayoutMargins
        textField.alignmentOutsets = UIEdgeInsets(
            top: margins.top,
            left: 0,
            bottom: margins.bottom,
            right: 0
        )
    }

    func configure(with itemConfig: Config) {
        self.itemConfig = itemConfig

        titleLabel.text = itemConfig.title
        titleLabel.isHidden = itemConfig.title.isEmpty

        textField.placeholder = itemConfig.placeholder
        textField.text = itemConfig.text
        textField.keyboardType = itemConfig.keyboardType
        textField.returnKeyType = itemConfig.returnKeyType
        textField.isEnabled = itemConfig.isEnabled
        textField.textAlignment = itemConfig.title.isEmpty ? .natural : .right
        textField.accessibilityLabel = itemConfig.accessibilityLabel

        isUserInteractionEnabled = itemConfig.isEnabled
        if itemConfig.isEnabled {
            accessibilityTraits.remove(.notEnabled)
        } else {
            accessibilityTraits.insert(.notEnabled)
        }
    }
}

extension TextFieldCollectionCell {
    override func didUpdateFocus(
        in context: UIFocusUpdateContext,
        with coordinator: UIFocusAnimationCoordinator
    ) {
        super.didUpdateFocus(in: context, with: coordinator)
        if textField.isFocused {
            layer.borderWidth = 3
            layer.borderColor = UIColor.focusTint.cgColor
        } else {
            layer.borderWidth = 0
        }
    }

}

extension TextFieldCollectionCell: InteractiveCell {
    override var keyCommands: [UIKeyCommand]? {
        if textField.isFirstResponder {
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
        focusTextField()
    }
}

extension TextFieldCollectionCell: ValidatingTextFieldDelegate {
    func validatingTextField(_ sender: ValidatingTextField, textDidChange text: String) {
        itemConfig?.text = text
        itemConfig?.textDidChange?(text)
    }
}

extension TextFieldCollectionCell: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        itemConfig?.didPressReturn?(itemConfig?.nextInputID)
        return true
    }
}

extension TextFieldCollectionCell {
    final class Config: ListItemConfig {
        var inputID: String
        var nextInputID: String?

        var text: String

        var placeholder: String
        var accessibilityLabel: String?
        var keyboardType: UIKeyboardType
        var returnKeyType: UIReturnKeyType

        var textDidChange: ((String) -> Void)?

        var didPressReturn: ((_ nextInputID: String?) -> Void)?

        init(
            title: String? = nil,
            text: String,
            placeholder: String,
            accessibilityLabel: String? = nil,
            isEnabled: Bool = true,
            inputID: String,
            nextInputID: String? = nil,
            keyboardType: UIKeyboardType = .default,
            returnKeyType: UIReturnKeyType = .next,
            textDidChange: ((String) -> Void)? = nil,
            didPressReturn: ((_ nextInputID: String?) -> Void)? = nil
        ) {
            self.text = text
            self.placeholder = placeholder
            self.accessibilityLabel = accessibilityLabel
            self.inputID = inputID
            self.nextInputID = nextInputID
            self.keyboardType = keyboardType
            self.returnKeyType = returnKeyType
            self.textDidChange = textDidChange
            self.didPressReturn = didPressReturn
            super.init(title: title ?? placeholder, isEnabled: isEnabled)
        }

        override func isEqual(_ another: ListItemConfig?) -> Bool {
            guard let another = another as? Self else { return false }
            return super.isEqual(another)
                && self.inputID == another.inputID
                && self.placeholder == another.placeholder
                && self.accessibilityLabel == another.accessibilityLabel
                && self.keyboardType == another.keyboardType
                && self.returnKeyType == another.returnKeyType
                && self.nextInputID == another.nextInputID
        }

        override func hash(into hasher: inout Hasher) {
            super.hash(into: &hasher)
            hasher.combine(placeholder)
            hasher.combine(accessibilityLabel)
            hasher.combine(inputID)
            hasher.combine(nextInputID)
        }
    }
}

protocol TextFieldCollectionCellRegistering: TextFieldCollectionCell {}

extension TextFieldCollectionCellRegistering {
    static func makeRegistration()
        -> UICollectionView.CellRegistration<Self, TextFieldCollectionCell.Config>
    {
        return UICollectionView.CellRegistration<Self, TextFieldCollectionCell.Config> {
            cell, _, itemConfig in
            cell.configure(with: itemConfig)
        }
    }
}
