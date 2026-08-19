//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation

struct S3SigV4Credentials {
    let accessKeyID: String
    let secretAccessKey: String
    let sessionToken: String?

    init(accessKeyID: String, secretAccessKey: String, sessionToken: String?) {
        self.accessKeyID = accessKeyID
        self.secretAccessKey = secretAccessKey
        self.sessionToken = sessionToken
    }
}

struct S3SigV4Signer {
    private let algorithm = "AWS4-HMAC-SHA256"

    private let region: String
    private let service: String
    private let credentials: S3SigV4Credentials
    private let date: Date

    private let timestampFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
        return formatter
    }()

    private let shortDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyyMMdd"
        return formatter
    }()

    init(
        region: String,
        service: String = "s3",
        credentials: S3SigV4Credentials,
        date: Date = Date()
    ) {
        self.region = region
        self.service = service
        self.credentials = credentials
        self.date = date
    }

    func sign(_ request: inout URLRequest, body: ByteArray) {
        guard let url = request.url else {
            assertionFailure("Cannot sign request without URL")
            return
        }

        if Thread.isMainThread && body.count > 1024 {
            Diag.warning("Large request is being signed on main queue")
            assertionFailure()
        }

        let amzDate = makeTimestamp(date)
        let shortDate = makeShortDate(date)
        let payloadHash = body.sha256.asHexString

        request.setValue(hostHeader(for: url), forHTTPHeaderField: S3HeaderName.host)
        request.setValue(amzDate, forHTTPHeaderField: S3HeaderName.amzDate)
        request.setValue(payloadHash, forHTTPHeaderField: S3HeaderName.amzContentSHA256)
        if let sessionToken = credentials.sessionToken, sessionToken.isNotEmpty {
            request.setValue(sessionToken, forHTTPHeaderField: S3HeaderName.amzSecurityToken)
        }

        let canonicalHeaders = makeCanonicalHeaders(request)
        let signedHeaders = canonicalHeaders.map(\.name).joined(separator: ";")
        let canonicalRequest = [
            request.httpMethod ?? "GET",
            canonicalURI(for: url),
            canonicalQueryString(for: url),
            canonicalHeaders.map { "\($0.name):\($0.value)" }.joined(separator: "\n") + "\n",
            signedHeaders,
            payloadHash,
        ].joined(separator: "\n")

        let credentialScope = "\(shortDate)/\(region)/\(service)/aws4_request"
        let stringToSign = [
            algorithm,
            amzDate,
            credentialScope,
            ByteArray(utf8String: canonicalRequest).sha256.asHexString
        ].joined(separator: "\n")

        let signingKey = makeSigningKey(
            secretAccessKey: credentials.secretAccessKey,
            date: shortDate,
            region: region,
            service: service
        )
        let signature = hmac(key: signingKey, message: stringToSign).asHexString
        let authorization = "\(algorithm) " +
            "Credential=\(credentials.accessKeyID)/\(credentialScope), " +
            "SignedHeaders=\(signedHeaders), " +
            "Signature=\(signature)"
        request.setValue(authorization, forHTTPHeaderField: S3HeaderName.authorization)
    }

    private func makeCanonicalHeaders(_ request: URLRequest) -> [(name: String, value: String)] {
        let headers = request.allHTTPHeaderFields ?? [:]
        let normalizedHeaders = headers.reduce(into: [String: [String]]()) { result, header in
            let name = header.key.lowercased()
            guard name != S3HeaderName.authorization.lowercased() else { return }
            result[name, default: []].append(normalizeHeaderValue(header.value))
        }
        return normalizedHeaders
            .map { (name: $0.key, value: $0.value.joined(separator: ",")) }
            .sorted { $0.name < $1.name }
    }

    private func normalizeHeaderValue(_ value: String) -> String {
        value
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { $0.isNotEmpty }
            .joined(separator: " ")
    }

    private func canonicalURI(for url: URL) -> String {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.percentEncodedPath.isNotEmpty
        else {
            return "/"
        }
        return components.percentEncodedPath
    }

    private func canonicalQueryString(for url: URL) -> String {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let percentEncodedQuery = components.percentEncodedQuery,
              percentEncodedQuery.isNotEmpty
        else {
            return ""
        }

        let queryPairs = percentEncodedQuery
            .split(separator: "&", omittingEmptySubsequences: false)
            .map { pair -> (String, String) in
                let parts = pair.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
                let name = parts.first.map(String.init) ?? ""
                let value = parts.dropFirst().first.map(String.init) ?? ""
                return (
                    S3URLCoding.encode(S3URLCoding.decode(name), encodeSlash: true),
                    S3URLCoding.encode(S3URLCoding.decode(value), encodeSlash: true)
                )
            }
        return queryPairs
            .sorted { lhs, rhs in
                if lhs.0 == rhs.0 { return lhs.1 < rhs.1 }
                return lhs.0 < rhs.0
            }
            .map { "\($0.0)=\($0.1)" }
            .joined(separator: "&")
    }

    private func hostHeader(for url: URL) -> String {
        guard let host = url.host else { return "" }
        guard let port = url.port,
              !((url.scheme == "https" && port == 443) || (url.scheme == "http" && port == 80))
        else {
            return host
        }
        return "\(host):\(port)"
    }

    private func makeTimestamp(_ date: Date) -> String {
        return timestampFormatter.string(from: date)
    }

    private func makeShortDate(_ date: Date) -> String {
        return shortDateFormatter.string(from: date)
    }

    private func makeSigningKey(
        secretAccessKey: String,
        date: String,
        region: String,
        service: String
    ) -> ByteArray {
        let kSecret = ByteArray(utf8String: "AWS4\(secretAccessKey)")
        let kDate = hmac(key: kSecret, message: date)
        let kRegion = hmac(key: kDate, message: region)
        let kService = hmac(key: kRegion, message: service)
        return hmac(key: kService, message: "aws4_request")
    }

    private func hmac(key: ByteArray, message: String) -> ByteArray {
        return CryptoManager.hmacSHA256AnyKey(data: ByteArray(utf8String: message), key: key)
    }
}
