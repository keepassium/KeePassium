//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation

public protocol Attachment: AnyObject, Eraseable, SizeEstimating {
    var name: String { get set }
    var isCompressed: Bool { get }
    var data: ByteArray { get }

    var size: Int { get }

    func clone() -> Attachment
}
