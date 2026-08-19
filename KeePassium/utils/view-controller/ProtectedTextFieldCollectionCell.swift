//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import UIKit

final class ProtectedTextFieldCollectionCell: TextFieldCollectionCell {
    override var _trailingOffset: CGFloat { 12 }

    override func _makeTextField() -> ValidatingTextField {
        let field = ProtectedTextField(frame: .zero)
        field.isSecureTextEntry = true
        return field
    }
}
