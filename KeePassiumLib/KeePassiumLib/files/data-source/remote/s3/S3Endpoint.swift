//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation

struct S3Endpoint {
    let config: S3ConnectionConfig

    func objectURL() -> URL? {
        buildURL(pathKey: config.key, queryItems: [])
    }

    func listObjectsV2URL(prefix: String, continuationToken: String? = nil) -> URL? {
        var queryItems = [
            ("delimiter", "/"),
            ("list-type", "2"),
            ("max-keys", "1000"),
            ("prefix", prefix),
        ]
        if let continuationToken, continuationToken.isNotEmpty {
            queryItems.append(("continuation-token", continuationToken))
        }
        return buildURL(pathKey: "", queryItems: queryItems)
    }

    private func buildURL(pathKey key: String, queryItems: [(String, String)]) -> URL? {
        guard let endpointHost = config.endpoint.host else { return nil }
        var components = URLComponents()
        components.scheme = config.endpoint.scheme ?? "https"
        components.port = config.endpoint.port

        switch config.addressingStyle {
        case .virtualHosted:
            components.host = "\(config.bucket).\(endpointHost)"
            components.percentEncodedPath = key.isEmpty
                ? "/"
                : "/\(S3URLCoding.encodeObjectKeyPath(key))"
        case .pathStyle:
            components.host = endpointHost
            let encodedBucket = S3URLCoding.encodePathComponent(config.bucket)
            components.percentEncodedPath = key.isEmpty
                ? "/\(encodedBucket)"
                : "/\(encodedBucket)/\(S3URLCoding.encodeObjectKeyPath(key))"
        }

        if !queryItems.isEmpty {
            components.percentEncodedQuery = S3URLCoding.encodeQuery(queryItems)
        }
        return components.url
    }
}
