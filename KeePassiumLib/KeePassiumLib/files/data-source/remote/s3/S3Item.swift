//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation

public struct S3Item: RemoteFileItem {
    public let name: String
    public let isFolder: Bool
    public let config: S3ConnectionConfig
    public let fileInfo: FileInfo?

    public var supportsItemCreation: Bool { isFolder }
    public var belongsToCorporateAccount: Bool { false }

    public init(
        name: String,
        isFolder: Bool,
        config: S3ConnectionConfig,
        fileInfo: FileInfo? = nil
    ) {
        self.name = name
        self.isFolder = isFolder
        self.config = config
        self.fileInfo = fileInfo
    }

    public static func root(config: S3ConnectionConfig) -> S3Item {
        let rootPrefix = S3Prefix(serverValue: config.browsePrefix ?? config.key)
        let folderConfig = config.withKey(rootPrefix.value, accessMode: .browse, browsePrefix: rootPrefix.value)
        return S3Item(
            name: rootPrefix.value.isEmpty ? config.bucket : rootPrefix.folderName,
            isFolder: true,
            config: folderConfig
        )
    }

    public static func folder(prefix: String, parentConfig: S3ConnectionConfig) -> S3Item {
        let serverPrefix = S3Prefix(serverValue: prefix)
        return S3Item(
            name: serverPrefix.folderName,
            isFolder: true,
            config: parentConfig.withKey(serverPrefix.value, accessMode: .browse)
        )
    }

    public static func file(
        key: String,
        parentPrefix: String,
        parentConfig: S3ConnectionConfig,
        size: Int64?,
        lastModified: Date?,
        eTag: String?
    ) -> S3Item {
        let name = S3ObjectKey(serverValue: key).itemName(relativeTo: S3Prefix(serverValue: parentPrefix))
        let fileInfo = FileInfo(
            fileName: name,
            fileSize: size,
            creationDate: nil,
            modificationDate: lastModified,
            isInTrash: false,
            hash: eTag
        )
        return S3Item(
            name: name,
            isFolder: false,
            config: parentConfig.withKey(key, accessMode: .browse),
            fileInfo: fileInfo
        )
    }

    public func toPrefixedURL() -> URL {
        config.prefixedURL
    }

    public func appendingFileName(_ fileName: String) -> S3Item {
        assert(isFolder)
        let sanitizedName = String(fileName.drop(while: { $0 == "/" }))
        guard !sanitizedName.isEmpty else {
            assertionFailure("File name must not be empty")
            return self
        }
        let objectKey = config.key + sanitizedName
        let fileConfig = config.withKey(objectKey, accessMode: config.accessMode)
        return S3Item(name: sanitizedName, isFolder: false, config: fileConfig)
    }
}
