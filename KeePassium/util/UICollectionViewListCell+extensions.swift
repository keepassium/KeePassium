//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

extension UICollectionViewListCell {
    func applyStandardIndentation(level: Int? = nil) {
        if let level {
            indentationLevel = level
        }
        indentationWidth = ProcessInfo.isRunningOnMac ? 44 : 24
    }
}
