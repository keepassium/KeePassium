//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation

internal enum AttachmentDedupKey: Hashable {
    case digest(ByteArray)

    static func make(for attachment: Attachment) -> Self? {
        guard let att2 = attachment as? Attachment2 else {
            return nil
        }
        return .digest(att2.data.sha256)
    }
}
