//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation
import KeePassiumLib

struct S3Provider: Equatable, Hashable {
    static let allCases: [Self] = [
        .aws,
        .backblazeB2,
        .cloudflareR2,
        .digitalOcean,
        .iDriveE2,
        .wasabi,
        .custom
    ]

    enum FieldVisibility: Equatable {
        case editable
        case fixed
        case hidden
    }

    struct Region: Hashable {
        let code: String
    }

    let preset: S3Preset
    let iconSymbol: SymbolName?
    let defaultEndpoint: String?
    let defaultRegion: String
    let regions: [Region]
    let addressingStyle: S3AddressingStyle
    let endpointField: FieldVisibility
    let regionField: FieldVisibility
    let addressingField: FieldVisibility
    let allowsUntrustedCertificate: Bool

    var id: String { preset.rawValue }

    var displayName: String {
        RemoteConnectionType.s3Compatible(preset: preset).description
    }

    init(
        preset: S3Preset,
        iconSymbol: SymbolName? = .fileProviderS3,
        defaultEndpoint: String?,
        defaultRegion: String,
        regions: [Region],
        addressingStyle: S3AddressingStyle,
        endpointField: FieldVisibility,
        regionField: FieldVisibility,
        addressingField: FieldVisibility,
        allowsUntrustedCertificate: Bool = false
    ) {
        self.preset = preset
        self.iconSymbol = iconSymbol
        self.defaultEndpoint = defaultEndpoint
        self.defaultRegion = defaultRegion
        self.regions = regions
        self.addressingStyle = addressingStyle
        self.endpointField = endpointField
        self.regionField = regionField
        self.addressingField = addressingField
        self.allowsUntrustedCertificate = allowsUntrustedCertificate
    }

    static let aws = S3Provider(
        preset: .aws,
        defaultEndpoint: "https://s3.%region%.amazonaws.com",
        defaultRegion: "us-east-1",
        regions: [
            .init(code: "af-south-1"),
            .init(code: "ap-east-1"),
            .init(code: "ap-east-2"),
            .init(code: "ap-northeast-1"),
            .init(code: "ap-northeast-2"),
            .init(code: "ap-northeast-3"),
            .init(code: "ap-south-1"),
            .init(code: "ap-south-2"),
            .init(code: "ap-southeast-1"),
            .init(code: "ap-southeast-2"),
            .init(code: "ap-southeast-3"),
            .init(code: "ap-southeast-4"),
            .init(code: "ap-southeast-5"),
            .init(code: "ap-southeast-6"),
            .init(code: "ap-southeast-7"),
            .init(code: "ca-central-1"),
            .init(code: "ca-west-1"),
            .init(code: "eu-central-1"),
            .init(code: "eu-central-2"),
            .init(code: "eu-north-1"),
            .init(code: "eu-south-1"),
            .init(code: "eu-south-2"),
            .init(code: "eu-west-1"),
            .init(code: "eu-west-2"),
            .init(code: "eu-west-3"),
            .init(code: "il-central-1"),
            .init(code: "me-central-1"),
            .init(code: "me-south-1"),
            .init(code: "mx-central-1"),
            .init(code: "sa-east-1"),
            .init(code: "us-east-1"),
            .init(code: "us-east-2"),
            .init(code: "us-gov-east-1"),
            .init(code: "us-gov-west-1"),
            .init(code: "us-west-1"),
            .init(code: "us-west-2"),
        ],
        addressingStyle: .virtualHosted,
        endpointField: .fixed,
        regionField: .editable,
        addressingField: .editable
    )

    static let backblazeB2 = S3Provider(
        preset: .backblazeB2,
        defaultEndpoint: "https://s3.%region%.backblazeb2.com",
        defaultRegion: "us-west-002",
        regions: [
            .init(code: "eu-central-003"),
            .init(code: "us-east-005"),
            .init(code: "us-west-002"),
            .init(code: "us-west-004"),
        ],
        addressingStyle: .virtualHosted,
        endpointField: .fixed,
        regionField: .editable,
        addressingField: .editable
    )

    static let cloudflareR2 = S3Provider(
        preset: .cloudflareR2,
        defaultEndpoint: "https://<accountid>.r2.cloudflarestorage.com",
        defaultRegion: "auto",
        regions: [],
        addressingStyle: .virtualHosted,
        endpointField: .editable,
        regionField: .hidden,
        addressingField: .editable
    )

    static let digitalOcean = S3Provider(
        preset: .digitalOcean,
        defaultEndpoint: "https://%region%.digitaloceanspaces.com",
        defaultRegion: "nyc3",
        regions: [
            .init(code: "ams3"),
            .init(code: "atl1"),
            .init(code: "blr1"),
            .init(code: "fra1"),
            .init(code: "lon1"),
            .init(code: "mkc1"),
            .init(code: "nyc3"),
            .init(code: "ric1"),
            .init(code: "sfo2"),
            .init(code: "sfo3"),
            .init(code: "sgp1"),
            .init(code: "syd1"),
            .init(code: "tor1"),
        ],
        addressingStyle: .virtualHosted,
        endpointField: .fixed,
        regionField: .editable,
        addressingField: .editable
    )

    static let iDriveE2 = S3Provider(
        preset: .iDriveE2,
        defaultEndpoint: "https://s3.%region%.idrivee2.com",
        defaultRegion: "us-east-1",
        regions: [
            .init(code: "ap-northeast-1"),
            .init(code: "ap-southeast-1"),
            .init(code: "ca-east-1"),
            .init(code: "eu-central-1"),
            .init(code: "eu-central-2"),
            .init(code: "eu-south-1"),
            .init(code: "eu-west-1"),
            .init(code: "eu-west-2"),
            .init(code: "eu-west-3"),
            .init(code: "eu-west-4"),
            .init(code: "us-central-1"),
            .init(code: "us-east-1"),
            .init(code: "us-midwest-1"),
            .init(code: "us-southeast-1"),
            .init(code: "us-southwest-1"),
            .init(code: "us-west-1"),
            .init(code: "us-west-2"),
            .init(code: "us-west-3"),
            .init(code: "us-west-4"),
        ],
        addressingStyle: .virtualHosted,
        endpointField: .fixed,
        regionField: .editable,
        addressingField: .editable
    )

    static let wasabi = S3Provider(
        preset: .wasabi,
        defaultEndpoint: "https://s3.%region%.wasabisys.com",
        defaultRegion: "us-east-1",
        regions: [
            .init(code: "ap-northeast-1"),
            .init(code: "ap-northeast-2"),
            .init(code: "ap-southeast-1"),
            .init(code: "ap-southeast-2"),
            .init(code: "ca-central-1"),
            .init(code: "eu-central-1"),
            .init(code: "eu-central-2"),
            .init(code: "eu-south-1"),
            .init(code: "eu-west-1"),
            .init(code: "eu-west-2"),
            .init(code: "eu-west-3"),
            .init(code: "us-central-1"),
            .init(code: "us-east-1"),
            .init(code: "us-east-2"),
            .init(code: "us-west-1"),
            .init(code: "us-west-2"),
        ],
        addressingStyle: .virtualHosted,
        endpointField: .fixed,
        regionField: .editable,
        addressingField: .editable
    )

    static let custom = S3Provider(
        preset: .custom,
        defaultEndpoint: nil,
        defaultRegion: "us-east-1",
        regions: [],
        addressingStyle: .pathStyle,
        endpointField: .editable,
        regionField: .hidden,
        addressingField: .editable,
        allowsUntrustedCertificate: true
    )

    func defaultEndpointString(region: String? = nil) -> String? {
        guard let defaultEndpoint else { return nil }
        return defaultEndpoint.replacingOccurrences(of: "%region%", with: region ?? defaultRegion)
    }

    static func find(id: String?) -> S3Provider {
        guard let id,
              let preset = S3Preset(rawValue: id)
        else {
            return .aws
        }
        return S3Provider(preset: preset)
    }

    init(preset: S3Preset) {
        switch preset {
        case .aws: self = .aws
        case .backblazeB2: self = .backblazeB2
        case .cloudflareR2: self = .cloudflareR2
        case .digitalOcean: self = .digitalOcean
        case .iDriveE2: self = .iDriveE2
        case .wasabi: self = .wasabi
        case .custom: self = .custom
        }
    }

    init(from connectionType: RemoteConnectionType) {
        assert(connectionType.fileProvider == .keepassiumS3)
        guard case let .s3Compatible(preset) = connectionType else {
            assertionFailure("Unmapped S3 service: \(connectionType)")
            self = .aws
            return
        }
        self.init(preset: preset)
    }
}
