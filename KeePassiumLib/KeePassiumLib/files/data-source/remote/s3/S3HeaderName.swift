//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation

enum S3HeaderName {
    static let host = "Host"
    static let authorization = "Authorization"
    static let contentType = "Content-Type"
    static let ifNoneMatch = "If-None-Match"

    static let amzDate = "x-amz-date"
    static let amzContentSHA256 = "x-amz-content-sha256"
    static let amzSecurityToken = "x-amz-security-token"

    static let contentLength = "content-length"
    static let lastModified = "last-modified"
    static let eTag = "etag"
}
