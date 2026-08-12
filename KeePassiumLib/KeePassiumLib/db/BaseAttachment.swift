//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation

public class BaseAttachment {
    public var name: String
    public internal(set) var isCompressed: Bool
    public internal(set) var data: ByteArray {
        didSet {
            uncompressedSize = -1
        }
    }
    private var uncompressedSize: Int

    public var size: Int {
        if uncompressedSize < 0 {
            if isCompressed {
                let uncompressedData = try? data.gunzipped()
                uncompressedSize = uncompressedData?.count ?? 0
            } else {
                uncompressedSize = data.count
            }
        }
        return uncompressedSize
    }

    public var estimatedByteCount: Int {
        return size + name.utf8.count + MemoryLayout<Bool>.size
    }

    internal init(name: String, isCompressed: Bool, data: ByteArray) {
        self.name = name
        self.isCompressed = isCompressed
        self.data = data.clone()
        self.uncompressedSize = -1
    }

    deinit {
        erase()
    }

    public func erase() {
        name.erase()
        isCompressed = false
        data.erase()
        uncompressedSize = -1
    }
}
