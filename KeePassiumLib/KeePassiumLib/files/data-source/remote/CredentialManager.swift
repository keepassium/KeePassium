//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation

public enum OAuthScope: String, Codable, CaseIterable {
    case fullAccess
    case appFolder
}

public struct OAuthToken: Codable {
    public var accessToken: String
    public var refreshToken: String
    public var accountIdentifier: String?
    public var scope: OAuthScope
    public var acquired: Date
    public var lifespan: TimeInterval
    public var halflife: TimeInterval { lifespan / 2 }

    public init(
        accessToken: String,
        refreshToken: String,
        scope: OAuthScope = .fullAccess,
        acquired: Date,
        lifespan: TimeInterval,
        accountIdentifier: String? = nil
    ) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.scope = scope
        self.acquired = acquired
        self.lifespan = lifespan
        self.accountIdentifier = accountIdentifier
    }

    private enum CodingKeys: String, CodingKey {
        case accessToken
        case refreshToken
        case accountIdentifier
        case scope
        case acquired
        case lifespan
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.accessToken = try container.decode(String.self, forKey: .accessToken)
        self.refreshToken = try container.decode(String.self, forKey: .refreshToken)
        self.accountIdentifier = try container.decodeIfPresent(String.self, forKey: .accountIdentifier)
        self.scope = try container.decodeIfPresent(OAuthScope.self, forKey: .scope) ?? .fullAccess
        self.acquired = try container.decode(Date.self, forKey: .acquired)
        self.lifespan = try container.decode(TimeInterval.self, forKey: .lifespan)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(accessToken, forKey: .accessToken)
        try container.encode(refreshToken, forKey: .refreshToken)
        try container.encodeIfPresent(accountIdentifier, forKey: .accountIdentifier)
        try container.encode(scope, forKey: .scope)
        try container.encode(acquired, forKey: .acquired)
        try container.encode(lifespan, forKey: .lifespan)
    }
}

public final class NetworkCredential: Codable {
    public enum Kind {
        case anonymous(allowUntrustedCertificate: Bool)
        case usernamePassword(
            username: String,
            password: String,
            allowUntrustedCertificate: Bool
        )
        case oauthToken(OAuthToken)
        case s3(S3Credential)
    }

    public let kind: Kind

    public init(kind: Kind) {
        self.kind = kind
    }

    public convenience init(allowUntrustedCertificate: Bool) {
        self.init(kind: .anonymous(allowUntrustedCertificate: allowUntrustedCertificate))
    }

    public convenience init(username: String, password: String, allowUntrustedCertificate: Bool) {
        self.init(kind: .usernamePassword(
            username: username,
            password: password,
            allowUntrustedCertificate: allowUntrustedCertificate
        ))
    }

    public convenience init(oauthToken: OAuthToken) {
        self.init(kind: .oauthToken(oauthToken))
    }

    public convenience init(s3Credential: S3Credential) {
        self.init(kind: .s3(s3Credential))
    }

    public var allowUntrustedCertificate: Bool {
        switch kind {
        case .anonymous(let allow),
             .usernamePassword(_, _, let allow):
            return allow
        case .oauthToken:
            return false
        case .s3(let s3Credential):
            return s3Credential.allowUntrustedCertificate
        }
    }

    public var oauthToken: OAuthToken? {
        if case .oauthToken(let token) = kind { return token }
        return nil
    }

    public var s3Credential: S3Credential? {
        if case .s3(let s3Credential) = kind { return s3Credential }
        return nil
    }

    internal func serialize() -> Data {
        return try! JSONEncoder().encode(self)
    }

    internal static func deserialize(from data: Data) -> NetworkCredential? {
        return try? JSONDecoder().decode(NetworkCredential.self, from: data)
    }

    private enum StoredType: Int, Codable {
        case usernamePassword = 0
        case oauthToken = 1
        case anonymous = 2
        case s3 = 3
    }

    private enum CodingKeys: String, CodingKey {
        case type
        case username
        case password
        case allowUntrustedCertificate
        case oauthToken
        case s3Credential
    }

    public convenience init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decodeIfPresent(StoredType.self, forKey: .type)
            ?? .usernamePassword
        switch type {
        case .usernamePassword:
            self.init(
                username: try container.decode(String.self, forKey: .username),
                password: try container.decode(String.self, forKey: .password),
                allowUntrustedCertificate: try container.decode(
                    Bool.self,
                    forKey: .allowUntrustedCertificate
                )
            )
        case .oauthToken:
            self.init(oauthToken: try container.decode(OAuthToken.self, forKey: .oauthToken))
        case .anonymous:
            self.init(
                allowUntrustedCertificate: try container.decode(
                    Bool.self,
                    forKey: .allowUntrustedCertificate
                )
            )
        case .s3:
            self.init(s3Credential: try container.decode(S3Credential.self, forKey: .s3Credential))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch kind {
        case .anonymous(let allowUntrustedCertificate):
            try container.encode(StoredType.anonymous, forKey: .type)
            try container.encode(allowUntrustedCertificate, forKey: .allowUntrustedCertificate)
        case .usernamePassword(let username, let password, let allowUntrustedCertificate):
            try container.encode(StoredType.usernamePassword, forKey: .type)
            try container.encode(username, forKey: .username)
            try container.encode(password, forKey: .password)
            try container.encode(allowUntrustedCertificate, forKey: .allowUntrustedCertificate)
        case .oauthToken(let token):
            try container.encode(StoredType.oauthToken, forKey: .type)
            try container.encode(token, forKey: .oauthToken)
        case .s3(let s3Credential):
            try container.encode(StoredType.s3, forKey: .type)
            try container.encode(s3Credential, forKey: .s3Credential)
        }
    }

    public func toURLCredential() -> URLCredential {
        switch kind {
        case let .usernamePassword(username, password, _):
            return URLCredential(user: username, password: password, persistence: .none)
        case .anonymous:
            return URLCredential(user: "", password: "", persistence: .none)
        case .oauthToken, .s3:
            assertionFailure("toURLCredential() is not applicable to \(kind)")
            return URLCredential(user: "", password: "", persistence: .none)
        }
    }
}

public final class CredentialManager {
    public static let shared = CredentialManager()

    private init() {
    }

    public func get(for url: URL) -> NetworkCredential? {
        do {
            return try Keychain.shared.getNetworkCredential(for: url)
        } catch {
            Diag.error("Failed to get network credential [message: \(error.localizedDescription)]")
            return nil
        }
    }

    public func store(credential: NetworkCredential, for url: URL) {
        do {
            try Keychain.shared.store(networkCredential: credential, for: url)
        } catch {
            Diag.error("Failed to store network credential [message: \(error.localizedDescription)]")
        }
    }

    public func remove(for url: URL) {
        do {
            try Keychain.shared.removeNetworkCredential(for: url)
        } catch {
            Diag.error("Failed to remove network credential [message: \(error.localizedDescription)]")
        }
    }

    public func removeAll() {
        do {
            try Keychain.shared.removeAllNetworkCredentials()
        } catch {
            Diag.error("Failed to remove network credentials [message: \(error.localizedDescription)]")
        }
    }
}
