//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import KeePassiumLib
import UIKit

protocol GroupEditorTitleCellDelegate: AnyObject {
    func didPressReturn(in cell: GroupEditorTitleCell)
    func didPressChangeIcon(at popoverAnchor: PopoverAnchor?, in cell: GroupEditorTitleCell)
    func didPressRandomizer(for textInput: TextInputView, in cell: GroupEditorTitleCell)
    func isValid(groupName: String, in cell: GroupEditorTitleCell) -> Bool
    func didChangeName(name: String, in cell: GroupEditorTitleCell)
    func didChangeValidity(isValid: Bool, in cell: GroupEditorTitleCell)
}

final class GroupEditorTitleCell: UICollectionViewListCell {
    enum Presentation {
        case normal
        case invalid
    }

    private lazy var iconButton: UIButton = {
        var config = UIButton.Configuration.tinted()
        config.cornerStyle = .fixed
        config.background.cornerRadius = 0
        config.baseForegroundColor = .iconTint
        let button = UIButton(configuration: config, primaryAction: UIAction { [weak self] action in
            guard let self else { return }
            let popoverAnchor = action.presentationSourceItem?.asPopoverAnchor
            delegate?.didPressChangeIcon(at: popoverAnchor, in: self)
        })
        button.accessibilityLabel = LString.fieldIcon
        button.accessibilityTraits.insert(.image)
        return button
    }()

    private lazy var nameTextField: ValidatingTextField = {
        let textField = ValidatingTextField(frame: .zero)
        textField.font = .preferredFont(forTextStyle: .headline)
        textField.textColor = .label
        textField.adjustsFontForContentSizeCategory = true
        textField.borderStyle = .none
        textField.borderWidth = 0
        textField.placeholder = LString.titleGroupName
        textField.accessibilityLabel = LString.titleGroupName
        textField.autocapitalizationType = .none
        textField.invalidBackgroundColor = nil

        textField.delegate = self
        textField.validityDelegate = self
        return textField
    }()

    var presentation: Presentation = .normal {
        didSet {
            setNeedsUpdateConfiguration()
        }
    }

    weak var delegate: GroupEditorTitleCellDelegate? {
        didSet {
            updateValidity()
        }
    }

    var name: String? {
        get { nameTextField.text }
        set {
            if nameTextField.text != newValue {
                nameTextField.text = newValue
            }
            updateValidity()
        }
    }

    var icon: UIImage? {
        didSet {
            iconButton.configuration?.image = icon?.downscalingToSquare(maxSidePoints: 30)
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    private func setupView() {
        iconButton.setContentHuggingPriority(.required, for: .horizontal)
        iconButton.setContentHuggingPriority(.defaultLow, for: .vertical)
        iconButton.setContentCompressionResistancePriority(.required, for: .horizontal)
        contentView.addSubview(iconButton)
        contentView.addSubview(nameTextField)
        iconButton.translatesAutoresizingMaskIntoConstraints = false
        nameTextField.translatesAutoresizingMaskIntoConstraints = false
        let margins = contentView.layoutMarginsGuide
        NSLayoutConstraint.activate([
            iconButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            iconButton.topAnchor.constraint(equalTo: contentView.topAnchor),
            iconButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),

            nameTextField.leadingAnchor.constraint(equalTo: iconButton.trailingAnchor, constant: 16),
            nameTextField.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
            nameTextField.topAnchor.constraint(equalTo: contentView.topAnchor),
            nameTextField.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            nameTextField.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
        ])
        accessibilityElements = [iconButton, nameTextField]
    }

    override func updateConfiguration(using state: UICellConfigurationState) {
        super.updateConfiguration(using: state)
        var background = defaultBackgroundConfiguration().updated(for: state)
        switch presentation {
        case .normal:
            break
        case .invalid:
            background.backgroundColor = .errorTint
        }
        backgroundConfiguration = background
    }

    private func updateValidity() {
        let isValid = nameTextField.isValid
        presentation = isValid ? .normal : .invalid
        delegate?.didChangeValidity(isValid: isValid, in: self)
    }

    public func focus() {
        nameTextField.becomeFirstResponder()
        if [LString.defaultNewGroupName, LString.defaultNewSmartGroupName].contains(nameTextField.text) {
            nameTextField.selectAll(nil)
        }
    }
}

extension GroupEditorTitleCell: ValidatingTextFieldDelegate {
    func validatingTextFieldShouldValidate(_ sender: ValidatingTextField) -> Bool {
        return delegate?.isValid(groupName: sender.text ?? "", in: self) ?? true
    }

    func validatingTextField(_ sender: ValidatingTextField, validityDidChange isValid: Bool) {
        updateValidity()
    }

    func validatingTextField(_ sender: ValidatingTextField, textDidChange text: String) {
        delegate?.didChangeName(name: text, in: self)
    }
}

extension GroupEditorTitleCell: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        guard nameTextField.isValid else {
            nameTextField.becomeFirstResponder()
            nameTextField.shake()
            return true
        }
        delegate?.didPressReturn(in: self)
        nameTextField.resignFirstResponder()
        return true
    }

    func textField(
        _ textField: UITextField,
        editMenuForCharactersIn range: NSRange,
        suggestedActions: [UIMenuElement]
    ) -> UIMenu? {
        return textField.addRandomizerEditMenu(to: suggestedActions)
    }
}

extension GroupEditorTitleCell: TextInputEditMenuDelegate {
    func textInputDidRequestRandomizer(_ textInput: TextInputView) {
        delegate?.didPressRandomizer(for: textInput, in: self)
    }
}
