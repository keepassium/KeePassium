//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation

public extension URL {
    var isS3FileURL: Bool {
        S3URLHelper.urlToConfig(self) != nil
    }

    var s3ConnectionConfig: S3ConnectionConfig? {
        S3URLHelper.urlToConfig(self)
    }

    var s3LocationDescription: String? {
        S3URLHelper.getDescription(for: self)
    }
}

public enum S3URLHelper {
    public static let s3ShortLabel = "S3"

    public static let schemePrefix = "s3"
    public static let endpointSchemes = ["http", "https"]
    public static let prefixedSchemes = endpointSchemes.map {
        "\(schemePrefix)\(urlSchemePrefixSeparator)\($0)"
    }
    private static let defaultRegion = "us-east-1"

    private enum Key {
        static let region = "region"
        static let style = "style"
        static let preset = "preset"
        static let accessMode = "mode"
        static let browsePrefix = "browsePrefix"
    }

    static func build(from config: S3ConnectionConfig) -> URL {
        let endpointScheme = config.endpoint.scheme ?? "https"
        var components = URLComponents()
        components.scheme = [schemePrefix, endpointScheme]
            .joined(separator: String(urlSchemePrefixSeparator))
        components.host = config.endpoint.host
        components.port = config.endpoint.port
        components.percentEncodedPath = percentEncodedPath(for: config)

        var queryItems = [
            (Key.region, config.region),
            (Key.style, config.addressingStyle.rawValue),
            (Key.accessMode, config.accessMode.rawValue),
        ]
        if let presetID = config.presetID, presetID.isNotEmpty {
            queryItems.append((Key.preset, presetID))
        }
        if let browsePrefix = config.browsePrefix, browsePrefix.isNotEmpty {
            queryItems.append((Key.browsePrefix, S3Prefix(browsePrefix).value))
        }
        components.percentEncodedQuery = S3URLCoding.encodeQuery(queryItems)
        return components.url!
    }

    public static func urlToConfig(_ prefixedURL: URL) -> S3ConnectionConfig? {
        guard prefixedURL.schemePrefix == schemePrefix,
              let endpointScheme = prefixedURL.schemeWithoutPrefix,
              endpointSchemes.contains(endpointScheme),
              let components = URLComponents(url: prefixedURL, resolvingAgainstBaseURL: false),
              let host = components.host
        else {
            return nil
        }

        let pathParts = components.percentEncodedPath
            .drop(while: { $0 == "/" })
            .split(separator: "/", omittingEmptySubsequences: false)
            .map(String.init)
        guard let encodedBucket = pathParts.first, !encodedBucket.isEmpty else { return nil }
        let bucket = S3URLCoding.decode(encodedBucket)
        let key = S3URLCoding.decode(pathParts.dropFirst().joined(separator: "/"))

        var endpointComponents = URLComponents()
        endpointComponents.scheme = endpointScheme
        endpointComponents.host = host
        endpointComponents.port = components.port
        guard let endpoint = endpointComponents.url else { return nil }

        let queryItems = prefixedURL.queryItems
        let region = queryItems[Key.region] ?? Self.defaultRegion
        let addressingStyle = queryItems[Key.style]
            .flatMap(S3AddressingStyle.init(rawValue:)) ?? .virtualHosted
        let accessMode = queryItems[Key.accessMode]
            .flatMap(S3AccessMode.init(rawValue:)) ?? .browse
        let presetID = queryItems[Key.preset]
        let browsePrefix = queryItems[Key.browsePrefix]

        return S3ConnectionConfig(
            endpoint: endpoint,
            region: region,
            bucket: bucket,
            key: key,
            addressingStyle: addressingStyle,
            presetID: presetID,
            accessMode: accessMode,
            browsePrefix: browsePrefix
        )
    }

    static func getDescription(for prefixedURL: URL) -> String? {
        guard let config = urlToConfig(prefixedURL) else { return nil }
        let endpointRepresentation = getEndpointDescription(config.endpoint)
        var result = "\(s3ShortLabel) → "
        switch config.addressingStyle {
        case .virtualHosted:
            result += "\(config.bucket).\(config.region).\(endpointRepresentation)"
        case .pathStyle:
            result += "\(endpointRepresentation)/\(config.region)/\(config.bucket)"
        }
        if config.key.isNotEmpty {
            result += "/\(config.key)"
        }
        return result
    }

    private static func getEndpointDescription(_ endpoint: URL) -> String {
        var result = endpoint.host ?? ""
        if let port = endpoint.port {
            result += ":\(port)"
        }
        let path = endpoint.path
        if path.isNotEmpty && path != "/" {
            result += path.hasPrefix("/") ? path : "/\(path)"
        }
        while result.hasSuffix("/") {
            result.removeLast()
        }
        return result
    }

    private static func percentEncodedPath(for config: S3ConnectionConfig) -> String {
        let encodedBucket = S3URLCoding.encodePathComponent(config.bucket)
        guard config.key.isNotEmpty else { return "/\(encodedBucket)" }
        return "/\(encodedBucket)/\(S3URLCoding.encodeObjectKeyPath(config.key))"
    }
}

public extension S3ConnectionConfig {
    init?(prefixedURL url: URL) {
        guard let config = S3URLHelper.urlToConfig(url) else { return nil }
        self = config
    }

    var prefixedURL: URL {
        S3URLHelper.build(from: self)
    }
}
