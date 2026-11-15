//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation

public enum S3Preset: String, CaseIterable {
    case aws = "aws"
    case backblazeB2 = "b2"
    case cloudflareR2 = "r2"
    case digitalOcean = "do"
    case iDriveE2 = "idrive"
    case wasabi = "wasabi"
    case custom = "custom"
}

public enum S3AddressingStyle: String, CaseIterable {
    case virtualHosted
    case pathStyle
}

public enum S3AccessMode: String, CaseIterable {
    case browse
    case direct
}

public struct S3Credential: Codable, Equatable {
    public var accessKeyID: String
    public var secretAccessKey: String
    public var sessionToken: String?
    public var allowUntrustedCertificate: Bool

    public init(
        accessKeyID: String,
        secretAccessKey: String,
        sessionToken: String?,
        allowUntrustedCertificate: Bool
    ) {
        self.accessKeyID = accessKeyID
        self.secretAccessKey = secretAccessKey
        self.sessionToken = sessionToken
        self.allowUntrustedCertificate = allowUntrustedCertificate
    }
}

public struct S3ConnectionConfig: Equatable {
    public var endpoint: URL
    public var region: String
    public var bucket: String
    public var key: String
    public var addressingStyle: S3AddressingStyle
    public var presetID: String?
    public var accessMode: S3AccessMode
    public var browsePrefix: String?

    public init(
        endpoint: URL,
        region: String,
        bucket: String,
        key: String,
        addressingStyle: S3AddressingStyle,
        presetID: String?,
        accessMode: S3AccessMode,
        browsePrefix: String? = nil
    ) {
        self.endpoint = endpoint
        self.region = region
        self.bucket = bucket
        self.key = key
        self.addressingStyle = addressingStyle
        self.presetID = presetID
        self.accessMode = accessMode
        self.browsePrefix = browsePrefix
    }

    public var normalizedBrowsePrefix: String {
        S3Prefix(browsePrefix ?? "").value
    }

    public func withKey(
        _ key: String,
        accessMode: S3AccessMode? = nil,
        browsePrefix: String? = nil
    ) -> S3ConnectionConfig {
        S3ConnectionConfig(
            endpoint: endpoint,
            region: region,
            bucket: bucket,
            key: key,
            addressingStyle: addressingStyle,
            presetID: presetID,
            accessMode: accessMode ?? self.accessMode,
            browsePrefix: browsePrefix ?? self.browsePrefix
        )
    }
}

public struct S3Prefix: Equatable {

    public let value: String

    public init(_ prefix: String) {
        var normalized = prefix.trimmingCharacters(in: .whitespacesAndNewlines)
        while normalized.hasPrefix("/") {
            normalized.removeFirst()
        }
        value = normalized.isEmpty ? "" : normalized.withTrailingSlash()
    }

    init(serverValue: String) {
        value = serverValue
    }

    public var folderName: String {
        let trimmedPrefix = value.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard trimmedPrefix.isNotEmpty else { return "/" }
        return trimmedPrefix.split(separator: "/").last.map(String.init) ?? trimmedPrefix
    }
}

public struct S3ObjectKey: Equatable {
    public let value: String

    public init(userInput key: String) {
        var normalized = key.trimmingCharacters(in: .whitespacesAndNewlines)
        while normalized.hasPrefix("/") {
            normalized.removeFirst()
        }
        value = normalized
    }

    init(serverValue: String) {
        value = serverValue
    }

    public func itemName(relativeTo prefix: S3Prefix) -> String {
        var remainder = value
        if prefix.value.isNotEmpty, value.hasPrefix(prefix.value) {
            remainder.removeFirst(prefix.value.count)
        }
        return remainder.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }
}

enum S3URLCoding {
    private static let unreservedBytes: Set<UInt8> = {
        var bytes = Set<UInt8>()
        bytes.formUnion(65...90)
        bytes.formUnion(97...122)
        bytes.formUnion(48...57)
        bytes.formUnion([45, 46, 95, 126])
        return bytes
    }()

    static func encode(_ string: String, encodeSlash: Bool) -> String {
        var encoded = ""
        for byte in string.utf8 {
            if unreservedBytes.contains(byte) || (!encodeSlash && byte == 47) {
                encoded.append(Character(UnicodeScalar(Int(byte))!))
            } else {
                encoded += String(format: "%%%02X", byte)
            }
        }
        return encoded
    }

    static func encodePathComponent(_ string: String) -> String {
        encode(string, encodeSlash: true)
    }

    static func encodeObjectKeyPath(_ key: String) -> String {
        encode(key, encodeSlash: false)
    }

    static func decode(_ string: String) -> String {
        string.removingPercentEncoding ?? string
    }

    static func encodeQuery(_ queryItems: [(String, String)]) -> String {
        queryItems
            .map { (name: encode($0.0, encodeSlash: true), value: encode($0.1, encodeSlash: true)) }
            .sorted { lhs, rhs in
                if lhs.name == rhs.name {
                    return lhs.value < rhs.value
                }
                return lhs.name < rhs.name
            }
            .map { "\($0.name)=\($0.value)" }
            .joined(separator: "&")
    }
}

enum S3XMLName {
    static func localPart(_ name: String) -> String {
        name.split(separator: ":", maxSplits: 1).last.map(String.init) ?? name
    }
}
