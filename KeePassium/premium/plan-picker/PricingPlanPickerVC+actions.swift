//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import UIKit

extension PricingPlanPickerVC {
    override var keyCommands: [UIKeyCommand]? {
        return [
            UIKeyCommand(input: "\r", modifierFlags: [], action: #selector(_activateFocusedCell)),
            UIKeyCommand(input: " ", modifierFlags: [], action: #selector(_activateFocusedCell)),
        ]
    }

    @objc private func _activateFocusedCell() {
        guard let focusedCell = _collectionView.visibleCells.first(where: \.isFocused),
              let interactiveCell = focusedCell as? InteractiveCell
        else { return }
        interactiveCell.performPrimaryAction()
    }
}
