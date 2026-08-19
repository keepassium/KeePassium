//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib

// swiftlint:disable line_length
extension LString {

    public static let connectionTypeS3Custom = NSLocalizedString(
        "[StorageService/S3/Custom/title]",
        value: "Custom S3 storage",
        comment: "Title of a storage provider: a user-configured S3-compatible endpoint. Keep `S3` as-is.")

    public static let sectionS3Endpoint = NSLocalizedString(
        "[RemoteConnection/S3/Section/Endpoint/title]",
        value: "Endpoint",
        comment: "Title of a section: S3 server address, port, region. https://docs.aws.amazon.com/glossary/latest/reference/glos-chap.html#endpoint")

    public static let titleS3EndpointURL = NSLocalizedString(
        "[RemoteConnection/S3/EndpointURL/title]",
        value: "Endpoint URL",
        comment: "Title of an S3 connection parameter: server endpoint URL.")

    public static let titleS3Addressing = NSLocalizedString(
        "[RemoteConnection/S3/Addressing/title]",
        value: "Addressing",
        comment: "Title of a picker: how to format S3 URLs.")

    public static let titleS3AddressingVirtualHosted = NSLocalizedString(
        "[RemoteConnection/S3/Addressing/VirtualHosted/title]",
        value: "Virtual-hosted",
        comment: "Title of a picker value: bucket in the subdomain. In context: 'Addressing: Virtual-hosted'. https://docs.aws.amazon.com/AmazonS3/latest/userguide/VirtualHosting.html#virtual-hosted-style-access")

    public static let titleS3AddressingPathStyle = NSLocalizedString(
        "[RemoteConnection/S3/Addressing/PathStyle/title]",
        value: "Path-style",
        comment: "Title of a picker value: bucket in the URL path. In context: 'Addressing: Path-style'. https://docs.aws.amazon.com/AmazonS3/latest/userguide/VirtualHosting.html#path-style-access")

    public static let titleS3Region = NSLocalizedString(
        "[RemoteConnection/S3/Region/title]",
        value: "Region",
        comment: "Title of an S3 connection parameter: datacenter region. For example: `Region: us-east-1`.")

    public static let titleS3Bucket = NSLocalizedString(
        "[RemoteConnection/S3/Bucket/title]",
        value: "Bucket",
        comment: "Title of an S3 connection parameter. 'Bucket' is S3 terminology.")

    public static let sectionS3File = NSLocalizedString(
        "[RemoteConnection/S3/Section/File/title]",
        value: "File",
        comment: "Title of a section: which remote file to open.")

    public static let titleS3AccessMode = NSLocalizedString(
        "[RemoteConnection/S3/AccessMode/title]",
        value: "Mode",
        comment: "Title of a picker: 'Browse' vs 'Direct Object Key' mode for opening an S3 file.")

    public static let titleS3AccessModeBrowse = NSLocalizedString(
        "[RemoteConnection/S3/AccessMode/Browse/title]",
        value: "Browse",
        comment: "Title of a picker value: the user will navigate folders to select a file. In context: 'Mode: Browse'.")

    public static let titleS3AccessModeDirect = NSLocalizedString(
        "[RemoteConnection/S3/AccessMode/Direct/title]",
        value: "Direct Object Key",
        comment: "Title of a picker value: the user will enter the precise file location. In context: 'Mode: Direct Object Key'. 'Object key' is S3 terminology.")

    public static let s3BrowseModeDescription = NSLocalizedString(
        "[RemoteConnection/S3/AccessMode/Browse/description]",
        value: "Browse mode requires s3:ListBucket permission on the selected prefix.",
        comment: "Description for S3 'Browse' mode. Keep `s3:ListBucket` as-is. 'Prefix' is S3 terminology.")

    public static let s3BrowseModePlaceholder = NSLocalizedString(
        "[RemoteConnection/S3/AccessMode/Browse/placeholder]",
        value: "Prefix (optional)",
        comment: "Placeholder for S3 browse mode. 'Prefix' is S3 terminology (folder-like path).")

    public static let s3DirectModePlaceholder = NSLocalizedString(
        "[RemoteConnection/S3/AccessMode/Direct/placeholder]",
        value: "keepass/passwords.kdbx",
        comment: "Placeholder for S3 direct access mode. An example file path.")

    public static let sectionS3Advanced = NSLocalizedString(
        "[RemoteConnection/S3/Section/Advanced/title]",
        value: "Advanced",
        comment: "Title of a section: expert-level settings.")

    public static let sectionS3Credentials = Self.titleCredentials
    public static let titleS3AccessKeyID = NSLocalizedString(
        "[RemoteConnection/S3/Credentials/AccessKeyID/title]",
        value: "Access Key ID",
        comment: "Title of S3 connection parameter. https://docs.aws.amazon.com/glossary/latest/reference/glos-chap.html#accesskeyID")

    public static let titleS3SecretAccessKey = NSLocalizedString(
        "[RemoteConnection/S3/Credentials/SecretAccessKey/title]",
        value: "Secret Access Key",
        comment: "Title of S3 connection parameter. https://docs.aws.amazon.com/glossary/latest/reference/glos-chap.html#SecretAccessKey")

    public static let titleS3SessionToken = NSLocalizedString(
        "[RemoteConnection/S3/Credentials/SessionToken/title]",
        value: "Session Token (optional)",
        comment: "Title of S3 connection parameter. https://docs.aws.amazon.com/glossary/latest/reference/glos-chap.html#temp_security_creds")

    public static let errorS3EndpointMustBeRootURL = NSLocalizedString(
        "[RemoteConnection/S3/Validation/EndpointRootURL]",
        value: "Endpoint URL must contain only a scheme, host, and optional port.",
        comment: "Validation error under the S3 endpoint URL field. Scheme/host/port are standard URL component names.")

    public static let errorS3EndpointInvalidURL = NSLocalizedString(
        "[RemoteConnection/S3/Validation/EndpointInvalidURL]",
        value: "Endpoint URL is invalid. Use http[s]://host[:port]",
        comment: "Validation error under the S3 endpoint URL field. Keep `http[s]://host[:port]` as-is.")

    public static let errorS3InvalidBucketName = NSLocalizedString(
        "[RemoteConnection/S3/Validation/InvalidBucket]",
        value: "Bucket name is incorrect. See diagnostic log for details.",
        comment: "Validation error under the S3 bucket name field.")

    public static let errorS3DottedBucketNeedsPathStyle = NSLocalizedString(
        "[RemoteConnection/S3/Validation/DottedBucket]",
        value: "Bucket names with dots require path-style addressing.",
        comment: "Validation warning under the bucket name field. Match `path-style` to the Addressing picker value.")
}
// swiftlint:enable line_length
