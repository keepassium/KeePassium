//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

final class ProtectedTextFieldCollectionCell: TextFieldCollectionCell {
    private weak var protectedTextField: ProtectedTextField?

    var quality: PasswordQuality? {
        get { protectedTextField?.quality }
        set { protectedTextField?.quality = newValue }
    }

    override func _makeTextField() -> ValidatingTextField {
        let field = ProtectedTextField(frame: .zero)
        field.isSecureTextEntry = true
        field.rightView = nil
        field.rightViewMode = .never
        protectedTextField = field
        return field
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        updateProtectionAccessory(isProtected: true)
        protectedTextField?.onSecureTextEntryChanged = { [weak self] isProtected in
            self?.updateProtectionAccessory(isProtected: isProtected)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    private func updateProtectionAccessory(isProtected: Bool) {
        accessories = [
            .protectionToggle(isOn: isProtected) { [weak self] isOn in
                self?.protectedTextField?.isSecureTextEntry = isOn
            },
        ]
    }
}
