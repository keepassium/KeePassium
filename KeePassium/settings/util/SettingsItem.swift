//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import UIKit

enum SettingsItem: Hashable, ListItemProtocol {
    case basic(_ config: BasicCell.Config)
    case toggle(_ config: ToggleCell.Config)
    case button(_ config: PillButtonCell.Config)
    case picker(_ config: PickerCell.Config)
    case textScale(_ config: TextScaleCell.Config)

    var canBeHighlighted: Bool {
        switch self {
        case .basic(let cfg):
            return cfg.handler != nil
        case .toggle:
            return false
        case .button(let cfg):
            return cfg.isEnabled && cfg.handler != nil
        case .picker:
            return true
        case .textScale:
            return false
        }
    }

    var primaryAction: (() -> Void)? {
        switch self {
        case .basic(let cfg):
            return cfg.handler
        case .button(let cfg):
            return cfg.isEnabled ? cfg.handler : nil
        case .toggle, .picker, .textScale:
            return nil
        }
    }
}
