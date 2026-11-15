//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import Foundation

enum DatabaseUnlockerPresentationMode: Equatable {
    case idle
    case compact(isDone: Bool)
    case full(isDone: Bool)

    static let compactToFullDelay: TimeInterval = 0.5

    static let successDisplayDuration: TimeInterval = 0.5

    var isUnlocking: Bool {
        switch self {
        case .idle:
            return false
        case .compact, .full:
            return true
        }
    }

    var isDone: Bool {
        switch self {
        case .idle:
            return false
        case .compact(let isDone), .full(let isDone):
            return isDone
        }
    }
}
