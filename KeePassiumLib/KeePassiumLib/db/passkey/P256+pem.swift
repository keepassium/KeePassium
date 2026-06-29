//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import CryptoKit
import Foundation
import OSLog

private let log = Logger(subsystem: "com.keepassium.crypto", category: "P256")

private let rawPrivateKeySize = 32

private let p256PrivateKeyASN1Prefix = Data(
// swiftlint:disable collection_alignment
    [0x30, 0x81, 0x87,
        0x02, 0x01, 0x00,
        0x30, 0x13,
            0x06, 0x07,
                0x2A, 0x86, 0x48, 0xCE, 0x3D, 0x02, 0x01,
            0x06, 0x08,
                0x2A, 0x86, 0x48, 0xCE, 0x3D, 0x03, 0x01, 0x07,
        0x04, 0x6D,
            0x30, 0x6B,
                0x02, 0x01, 0x01,
                0x04, 0x20
    ])
// swiftlint:enable collection_alignment

extension P256.Signing.PrivateKey {
    init(barebonesPEMRepresentation pem: String) throws {
        let parsed = try BarebonesPEMPrivateKeyParser.parse(
            pemRepresentation: pem,
            expectedPrefix: p256PrivateKeyASN1Prefix)
        let rawKeyRepresentation = parsed.prefix(rawPrivateKeySize)
        guard rawKeyRepresentation.count == rawPrivateKeySize else {
            log.debug("Unexpected raw key size: \(rawKeyRepresentation.count)")
            throw CryptoKitError.incorrectKeySize
        }
        try self.init(rawRepresentation: rawKeyRepresentation)
    }
}
