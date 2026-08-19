//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation
import KeePassiumLib

struct S3ConnectionProfile {
    enum ValidationIssue: CustomStringConvertible, CustomDebugStringConvertible {
        case invalidEndpointURL
        case endpointMustBeRootURL
        case dottedBucketNeedsPathStyle
        case invalidBucketName(BucketValidationIssue)

        enum BucketValidationIssue: String {
            case mustStartWithLetterOrNumber
            case mustEndWithLetterOrNumber
            case containsInvalidCharacters
            case looksLikeIPAddress
            case nameTooShort
            case nameTooLong
            case mustBeLowercase
            case containsDotDot
        }

        var description: String {
            switch self {
            case .invalidEndpointURL:
                return LString.errorS3EndpointInvalidURL
            case .endpointMustBeRootURL:
                return LString.errorS3EndpointMustBeRootURL
            case .dottedBucketNeedsPathStyle:
                return LString.errorS3DottedBucketNeedsPathStyle
            case .invalidBucketName:
                return LString.errorS3InvalidBucketName
            }
        }

        var debugDescription: String {
            switch self {
            case .invalidEndpointURL:
                return "Invalid endpoint URL"
            case .endpointMustBeRootURL:
                return "Endpoint must be root URL"
            case .dottedBucketNeedsPathStyle:
                return "Bucket name with dots requires path-style addressing"
            case .invalidBucketName(let bucketValidationIssue):
                return "Invalid bucket name (\(bucketValidationIssue))"
            }
        }
    }

    var provider: S3Provider
    var endpointText: String {
        didSet { endpointText = endpointText.trimmed() }
    }
    var region: String {
        didSet { region = region.trimmed() }
    }
    var addressingStyle: S3AddressingStyle
    var bucket: String {
        didSet { bucket = bucket.trimmed() }
    }
    var accessMode: S3AccessMode
    var browsePrefix: String {
        didSet { browsePrefix = browsePrefix.trimmed() }
    }
    var objectKey: String {
        didSet { objectKey = objectKey.trimmed() }
    }
    var accessKeyID: String {
        didSet { accessKeyID = accessKeyID.trimmed() }
    }
    var secretAccessKey: String {
        didSet { secretAccessKey = secretAccessKey.trimmed() }
    }
    var sessionToken: String {
        didSet { sessionToken = sessionToken.trimmed() }
    }
    var allowUntrusted: Bool

    var title: String { provider.displayName }

    var endpointPreview: String? {
        let scheme: String?
        let hostPort: String

        if let endpointURL,
           let host = endpointURL.host(percentEncoded: false)
        {
            scheme = endpointURL.scheme
            hostPort = endpointURL.port.map { "\(host):\($0)" } ?? host
        } else {
            var text = endpointText
            while text.hasSuffix("/") {
                text.removeLast()
            }
            scheme = nil
            hostPort = text
        }
        if hostPort.isEmpty {
            return nil
        }

        let addressed: String
        if bucket.isEmpty {
            addressed = hostPort
        } else {
            switch addressingStyle {
            case .virtualHosted:
                addressed = "\(bucket).\(hostPort)"
            case .pathStyle:
                addressed = "\(hostPort)/\(bucket)"
            }
        }
        if let scheme {
            return "\(scheme)://\(addressed)"
        }
        return addressed
    }

    private var unvalidatedEndpointURL: URL? {
        guard let url = URL(string: endpointText),
              let scheme = url.scheme,
              ["http", "https"].contains(scheme),
              url.host?.isNotEmpty == true
        else {
            return nil
        }
        return url
    }

    var endpointURL: URL? {
        guard let url = unvalidatedEndpointURL, isRootURL(url) else { return nil }
        return url
    }

    var validationIssue: ValidationIssue? {
        if endpointText.isNotEmpty && unvalidatedEndpointURL == nil {
            return .invalidEndpointURL
        }

        if let url = unvalidatedEndpointURL, !isRootURL(url) {
            return .endpointMustBeRootURL
        }

        if bucket.isEmpty { return nil }
        if bucket.count < 3 { return .invalidBucketName(.nameTooShort) }
        if bucket.count > 63 { return .invalidBucketName(.nameTooLong) }
        if bucket != bucket.lowercased() { return .invalidBucketName(.mustBeLowercase) }

        let alphanumeric = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789")
        let allowedCharacters = alphanumeric.union(CharacterSet(charactersIn: ".-"))

        guard bucket.unicodeScalars.allSatisfy(allowedCharacters.contains) else {
            return .invalidBucketName(.containsInvalidCharacters)
        }
        guard let first = bucket.unicodeScalars.first, alphanumeric.contains(first) else {
            return .invalidBucketName(.mustStartWithLetterOrNumber)
        }
        guard let last = bucket.unicodeScalars.last, alphanumeric.contains(last) else {
            return .invalidBucketName(.mustEndWithLetterOrNumber)
        }
        if bucket.contains("..") { return .invalidBucketName(.containsDotDot) }
        if isIPv4Address(bucket) { return .invalidBucketName(.looksLikeIPAddress) }
        if bucket.contains(".") && addressingStyle == .virtualHosted {
            return .dottedBucketNeedsPathStyle
        }
        return nil
    }

    private func isRootURL(_ url: URL) -> Bool {
        return ["", "/"].contains(url.path(percentEncoded: true))
            && url.user == nil
            && url.password == nil
            && url.query == nil
            && url.fragment == nil
    }

    private func isIPv4Address(_ value: String) -> Bool {
        let components = value.split(separator: ".", omittingEmptySubsequences: false)
        guard components.count == 4 else { return false }
        return components.allSatisfy { component in
            (1...3).contains(component.count)
                && component.allSatisfy(\.isNumber)
                && UInt8(component) != nil
        }
    }

    var isValid: Bool {
        guard validationIssue == nil,
              endpointURL != nil,
              region.isNotEmpty,
              bucket.isNotEmpty,
              accessKeyID.isNotEmpty,
              secretAccessKey.isNotEmpty
        else { return false }

        switch accessMode {
        case .browse:
            return true
        case .direct:
            return S3ObjectKey(userInput: objectKey).value.isNotEmpty
        }
    }

    var s3Credential: S3Credential? {
        guard accessKeyID.isNotEmpty,
              secretAccessKey.isNotEmpty
        else {
            return nil
        }
        return S3Credential(
            accessKeyID: accessKeyID,
            secretAccessKey: secretAccessKey,
            sessionToken: sessionToken.isEmpty ? nil : sessionToken,
            allowUntrustedCertificate: provider.allowsUntrustedCertificate && allowUntrusted
        )
    }

    var selectedModeConfig: S3ConnectionConfig? {
        guard let endpointURL else { return nil }
        switch accessMode {
        case .browse:
            let normalizedPrefix = S3Prefix(browsePrefix).value
            return  S3ConnectionConfig(
                endpoint: endpointURL,
                region: region,
                bucket: bucket,
                key: normalizedPrefix,
                addressingStyle: addressingStyle,
                presetID: provider.id,
                accessMode: accessMode,
                browsePrefix: normalizedPrefix
            )
        case .direct:
            let key = S3ObjectKey(userInput: objectKey).value
            return S3ConnectionConfig(
                endpoint: endpointURL,
                region: region,
                bucket: bucket,
                key: key,
                addressingStyle: addressingStyle,
                presetID: provider.id,
                accessMode: accessMode,
                browsePrefix: nil
            )
        }
    }

    var reauthFileConfig: S3ConnectionConfig? {
        guard let endpointURL else { return nil }
        let normalizedBrowsePrefix = S3Prefix(browsePrefix).value
        return S3ConnectionConfig(
            endpoint: endpointURL,
            region: region,
            bucket: bucket,
            key: objectKey,
            addressingStyle: addressingStyle,
            presetID: provider.id,
            accessMode: accessMode,
            browsePrefix: accessMode == .browse ? normalizedBrowsePrefix : nil
        )
    }

    init(
        provider: S3Provider,
        endpointText: String,
        region: String,
        addressingStyle: S3AddressingStyle,
        bucket: String = "",
        accessMode: S3AccessMode = .browse,
        browsePrefix: String = "",
        objectKey: String = "",
        accessKeyID: String = "",
        secretAccessKey: String = "",
        sessionToken: String = "",
        allowUntrusted: Bool = false
    ) {
        self.provider = provider
        self.endpointText = endpointText.trimmed()
        self.region = region.trimmed()
        self.addressingStyle = addressingStyle
        self.bucket = bucket.trimmed()
        self.accessMode = accessMode
        self.browsePrefix = browsePrefix.trimmed()
        self.objectKey = objectKey.trimmed()
        self.accessKeyID = accessKeyID.trimmed()
        self.secretAccessKey = secretAccessKey.trimmed()
        self.sessionToken = sessionToken.trimmed()
        self.allowUntrusted = allowUntrusted
    }

    static func makeDefault(provider: S3Provider = .custom) -> S3ConnectionProfile {
        S3ConnectionProfile(
            provider: provider,
            endpointText: provider.defaultEndpointString() ?? "",
            region: provider.defaultRegion,
            addressingStyle: provider.addressingStyle
        )
    }

    static func make(
        parsedConfig: S3ConnectionConfig,
        credential: NetworkCredential?
    ) -> S3ConnectionProfile {
        let provider = S3Provider.find(id: parsedConfig.presetID)
        let s3Credential = credential?.s3Credential
        return S3ConnectionProfile(
            provider: provider,
            endpointText: parsedConfig.endpoint.absoluteString,
            region: parsedConfig.region,
            addressingStyle: parsedConfig.addressingStyle,
            bucket: parsedConfig.bucket,
            accessMode: parsedConfig.accessMode,
            browsePrefix: parsedConfig.normalizedBrowsePrefix,
            objectKey: parsedConfig.key,
            accessKeyID: s3Credential?.accessKeyID ?? "",
            secretAccessKey: s3Credential?.secretAccessKey ?? "",
            sessionToken: s3Credential?.sessionToken ?? "",
            allowUntrusted: provider.allowsUntrustedCertificate
                ? (s3Credential?.allowUntrustedCertificate ?? false)
                : false
        )
    }

    mutating func applyProviderDefaults(_ provider: S3Provider) {
        let previousProvider = self.provider
        let currentRegion = region
        self.provider = provider
        if provider.regionField == .editable,
           currentRegion.isNotEmpty,
           currentRegion != previousProvider.defaultRegion
        {
            region = currentRegion
        } else {
            region = provider.defaultRegion
        }
        addressingStyle = provider.addressingStyle
        endpointText = provider.defaultEndpointString(region: region) ?? ""
        allowUntrusted = false
    }
}

extension NetworkCredential {
    convenience init?(_ profile: S3ConnectionProfile) {
        guard let s3Credential = profile.s3Credential else { return nil }
        self.init(s3Credential: s3Credential)
    }
}

private extension String {
    func trimmed() -> String {
        return self.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
