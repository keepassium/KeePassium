//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation

struct S3ListObject {
    var key: String
    var lastModified: Date?
    var eTag: String?
    var size: Int64?
}

struct S3ListResponse {
    var contents: [S3ListObject]
    var commonPrefixes: [String]
    var nextContinuationToken: String?
}

final class S3ListResponseParser {
    private enum XML {
        static let listBucketResult = "ListBucketResult"
        static let contents = "Contents"
        static let commonPrefixes = "CommonPrefixes"
        static let nextContinuationToken = "NextContinuationToken"
        static let key = "Key"
        static let lastModified = "LastModified"
        static let eTag = "ETag"
        static let size = "Size"
        static let prefix = "Prefix"
    }

    typealias ResponseParserStream = XMLParserStream<ListResponseParserContext>
    final class ListResponseParserContext: XMLDocumentContext { }
    final class ContentsReaderContext: XMLReaderContext {
        var object = S3ListObject(key: "", lastModified: nil, eTag: nil, size: nil)
    }
    final class CommonPrefixesReaderContext: XMLReaderContext {
        var prefix: String?
    }

    private var contents = [S3ListObject]()
    private var commonPrefixes = [String]()
    private var nextContinuationToken: String?

    func parse(data: Data) throws -> S3ListResponse {
        contents.removeAll()
        commonPrefixes.removeAll()
        nextContinuationToken = nil

        let xmlReader = XMLDocumentReader(xmlData: data, documentContext: ListResponseParserContext())
        xmlReader.pushReader(parseDocumentRoot, context: nil)
        try xmlReader.parse()
        return S3ListResponse(
            contents: contents,
            commonPrefixes: commonPrefixes,
            nextContinuationToken: nextContinuationToken
        )
    }

    private func parseDocumentRoot(_ xml: ResponseParserStream) throws {
        switch (S3XMLName.localPart(xml.name), xml.event) {
        case (XML.contents, .start):
            try xml.pushReader(parseContentsElement, context: ContentsReaderContext())
        case (XML.commonPrefixes, .start):
            try xml.pushReader(parseCommonPrefixesElement, context: CommonPrefixesReaderContext())
        case (XML.nextContinuationToken, .end):
            nextContinuationToken = Self.nonEmptyTrimmed(xml.value)
        case (XML.listBucketResult, .end):
            xml.popReader()
        default:
            break
        }
    }

    private func parseContentsElement(_ xml: ResponseParserStream) throws {
        let context = xml.readerContext as! ContentsReaderContext
        switch (S3XMLName.localPart(xml.name), xml.event) {
        case (XML.contents, .start):
            break
        case (XML.key, .end):
            context.object.key = xml.value ?? ""
        case (XML.lastModified, .end):
            context.object.lastModified = Self.nonEmptyTrimmed(xml.value).flatMap(Date.init(iso8601string:))
        case (XML.eTag, .end):
            context.object.eTag = Self.nonEmptyTrimmed(xml.value)?.strippingSurroundingQuotes()
        case (XML.size, .end):
            context.object.size = Self.nonEmptyTrimmed(xml.value).flatMap(Int64.init)
        case (XML.contents, .end):
            if context.object.key.isNotEmpty {
                contents.append(context.object)
            }
            xml.popReader()
        default:
            break
        }
    }

    private static func nonEmptyTrimmed(_ value: String?) -> String? {
        let trimmed = (value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private func parseCommonPrefixesElement(_ xml: ResponseParserStream) throws {
        let context = xml.readerContext as! CommonPrefixesReaderContext
        switch (S3XMLName.localPart(xml.name), xml.event) {
        case (XML.commonPrefixes, .start):
            break
        case (XML.prefix, .end):
            context.prefix = xml.value
        case (XML.commonPrefixes, .end):
            if let prefix = context.prefix, prefix.isNotEmpty {
                commonPrefixes.append(prefix)
            }
            xml.popReader()
        default:
            break
        }
    }
}

extension String {
    func strippingSurroundingQuotes() -> String {
        guard count >= 2,
              first == "\"",
              last == "\""
        else {
            return self
        }
        return String(dropFirst().dropLast())
    }
}
