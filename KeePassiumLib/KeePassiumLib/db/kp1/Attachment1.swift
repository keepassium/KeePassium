//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import Foundation

public class Attachment1: BaseAttachment, Attachment {
    public func clone() -> Attachment {
        return Attachment1(
            name: self.name,
            isCompressed: self.isCompressed,
            data: self.data
        )
    }
}
