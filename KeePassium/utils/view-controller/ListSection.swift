//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import Foundation

protocol ListSection: Hashable {
    var header: String? { get }
    var footer: String? { get }

    var topInset: CGFloat { get }

    var bottomInset: CGFloat { get }
}

extension ListSection {
    var topInset: CGFloat { 0 }
    var bottomInset: CGFloat { 0 }
}
