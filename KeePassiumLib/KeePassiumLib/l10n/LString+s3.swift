//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

extension LString {

    public static let errorS3InvalidCredentials = errorAuthenticationFailed

    public static let errorS3AccessDenied = NSLocalizedString(
        "[RemoteConnection/S3/Error/AccessDenied]",
        bundle: Bundle.framework,
        value: "The server denied access to this object.",
        comment: "Error message: S3 server refused the request.")

    public static let errorS3LocationNotFound = NSLocalizedString(
        "[RemoteConnection/S3/Error/LocationNotFound]",
        bundle: Bundle.framework,
        value: "Cannot reach this S3 bucket.",
        comment: "Error message: S3 endpoint/region/bucket combination cannot be resolved.")

    public static let errorS3RequestTimeTooSkewed = NSLocalizedString(
        "[RemoteConnection/S3/Error/RequestTimeTooSkewed]",
        bundle: Bundle.framework,
        value: "Your device clock is out of sync. Check the date and time settings.",
        comment: "Error message: request rejected due to client's time offset.")

    public static let errorS3UnexpectedResponseTemplate = NSLocalizedString(
        "[RemoteConnection/S3/Error/UnexpectedResponse/template]",
        bundle: Bundle.framework,
        value: "The server returned an unexpected response (%@).",
        comment: "Error message: S3 response could not be parsed. [underlyingError: String]")

    public static let errorS3UploadTooLarge = NSLocalizedString(
        "[RemoteConnection/S3/Error/UploadTooLarge]",
        bundle: Bundle.framework,
        value: "File exceeds the upload limit.",
        comment: "Error message: tried to upload too large a file.")

    public static let errorS3FolderTooLarge = NSLocalizedString(
        "[RemoteConnection/S3/Error/FolderTooLarge]",
        bundle: Bundle.framework,
        value: "There are too many objects with this prefix, try narrowing it down.",
        comment: "Error message: S3 prefix contains more objects than the app can list. 'Prefix' is an S3 term.")
}
