//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation

enum S3Operation {
    case head
    case get
    case put
    case list
}

struct S3ErrorMapper {
    private enum ErrorCode {
        static let expiredToken = "ExpiredToken"
        static let invalidSecurity = "InvalidSecurity"
        static let invalidToken = "InvalidToken"
        static let invalidAccessKeyId = "InvalidAccessKeyId"
        static let signatureDoesNotMatch = "SignatureDoesNotMatch"
        static let authorizationHeaderMalformed = "AuthorizationHeaderMalformed"
        static let accessDenied = "AccessDenied"
        static let noSuchBucket = "NoSuchBucket"
        static let noSuchKey = "NoSuchKey"
        static let requestTimeTooSkewed = "RequestTimeTooSkewed"
    }

    let statusCode: Int
    let responseData: Data
    let response: HTTPURLResponse
    let operation: S3Operation
    let config: S3ConnectionConfig

    var errorCode: String? {
        ErrorResponseParser.parse(data: responseData).code
    }

    func makeFileAccessError() -> FileAccessError {
        let code = ErrorResponseParser.parse(data: responseData).code

        let provider = config.presetID ?? "custom"
        let region = (provider == "custom") ? "-" : config.region
        // swiftlint:disable:next line_length
        Diag.error("S3 error [status: \(statusCode), code: \(code ?? "-"), operation: \(operation), mode: \(config.accessMode), provider: \(provider), region: \(region)]")

        switch (statusCode, code) {
        case (_, ErrorCode.expiredToken),
             (_, ErrorCode.invalidSecurity),
             (_, ErrorCode.invalidToken),
             (403, ErrorCode.invalidAccessKeyId),
             (403, ErrorCode.signatureDoesNotMatch):
            return .authorizationRequired(
                message: LString.errorS3InvalidCredentials,
                recoveryAction: LString.callToActionCheckConnectionSettings
            )
        case (403, ErrorCode.accessDenied),
             (403, nil):
            return .authorizationRequired(
                message: LString.errorS3AccessDenied,
                recoveryAction: LString.callToActionCheckConnectionSettings
            )
        case (400, ErrorCode.authorizationHeaderMalformed),
             (404, ErrorCode.noSuchBucket),
             (301, _),
             (307, _):
            return .serverSideError(message: LString.errorS3LocationNotFound)
        case (400, ErrorCode.requestTimeTooSkewed):
            return .serverSideError(message: LString.errorS3RequestTimeTooSkewed)
        case (404, ErrorCode.noSuchKey):
            return .fileDoesNotExist
        case (412, _):
            return .targetAlreadyExists
        case (404, _):
            return .fileDoesNotExist
        default:
            let message = String.localizedStringWithFormat(
                LString.errorS3UnexpectedResponseTemplate,
                code ?? String(statusCode)
            )
            return .serverSideError(message: message)
        }
    }
}

private final class ErrorResponseParser {
    private enum XML {
        static let error = "Error"
        static let code = "Code"
        static let message = "Message"
    }

    typealias ErrorParserStream = XMLParserStream<ErrorParserContext>
    final class ErrorParserContext: XMLDocumentContext { }

    private var code: String?
    private var message: String?

    static func parse(data: Data) -> (code: String?, message: String?) {
        let parser = ErrorResponseParser()
        let xmlReader = XMLDocumentReader(xmlData: data, documentContext: ErrorParserContext())
        xmlReader.pushReader(parser.parseErrorElement, context: nil)
        do {
            try xmlReader.parse()
        } catch {
            if !data.isEmpty {
                Diag.warning("Failed to parse S3 error response [size: \(data.count), message: \(error.localizedDescription)]")
            }
        }
        xmlReader.popReader()
        return (parser.code, parser.message)
    }

    private func parseErrorElement(_ xml: ErrorParserStream) throws {
        switch (S3XMLName.localPart(xml.name), xml.event) {
        case (XML.code, .end):
            code = (xml.value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        case (XML.message, .end):
            message = (xml.value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        case (XML.error, .end):
            xml.popReader()
        default:
            break
        }
    }
}
