//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation

public final class S3Manager: NSObject {
    public static let shared = S3Manager()

    public internal(set) static var maxUploadBodyBytes = 50 * 1024 * 1024

    private static let maxListItems = 5000

    private struct SessionPoolKey: Hashable {
        let endpoint: URL
        let accessKeyID: String
        let allowUntrustedCertificate: Bool
    }

    private let urlSessionConfiguration: URLSessionConfiguration
    private var urlSessionPool = [SessionPoolKey: URLSession]()
    private let poolLock = NSLock()

    override private init() {
        let config = URLSessionConfiguration.forRemoteDataSource

        config.urlCredentialStorage = nil
        urlSessionConfiguration = config
        super.init()
    }

    init(urlSessionConfiguration: URLSessionConfiguration) {
        urlSessionConfiguration.urlCredentialStorage = nil
        self.urlSessionConfiguration = urlSessionConfiguration
        super.init()
    }

    public func getFileInfo(
        url prefixedURL: URL,
        credential: NetworkCredential,
        timeout: Timeout,
        completionQueue: OperationQueue? = nil,
        completion: @escaping (Result<FileInfo, FileAccessError>) -> Void
    ) {
        assert(prefixedURL.schemePrefix != nil, "Expected a prefixed URL")
        guard let config = S3ConnectionConfig(prefixedURL: prefixedURL) else {
            Diag.error("Failed to parse S3 URL")
            finish(.failure(.internalError), on: completionQueue, completion: completion)
            return
        }
        getFileInfo(
            config: config,
            credential: credential,
            timeout: timeout,
            completionQueue: completionQueue,
            completion: completion
        )
    }

    public func getFileInfo(
        config: S3ConnectionConfig,
        credential: NetworkCredential,
        timeout: Timeout,
        completionQueue: OperationQueue? = nil,
        completion: @escaping (Result<FileInfo, FileAccessError>) -> Void
    ) {
        guard let request = makeSignedRequest(
            config: config,
            method: "HEAD",
            url: S3Endpoint(config: config).objectURL(),
            credential: credential,
            body: ByteArray(),
            timeout: timeout,
            cachePolicy: .forMetaInfo
        ) else {
            finish(.failure(.noInfoAvailable), on: completionQueue, completion: completion)
            return
        }

        performRequest(request, config: config, credential: credential, operation: .head) { result in
            switch result {
            case .success(let responseData):
                let fileInfo = Self.makeFileInfo(from: responseData.response, config: config)
                self.finish(.success(fileInfo), on: completionQueue, completion: completion)
            case .failure(let error):
                Diag.error("Failed to get file info [message: \(error.localizedDescription)]")
                self.finish(.failure(error), on: completionQueue, completion: completion)
            }
        }
    }

    public func downloadFile(
        url prefixedURL: URL,
        credential: NetworkCredential,
        timeout: Timeout,
        completionQueue: OperationQueue? = nil,
        completion: @escaping (Result<ByteArray, FileAccessError>) -> Void
    ) {
        guard let config = S3ConnectionConfig(prefixedURL: prefixedURL) else {
            finish(.failure(.internalError), on: completionQueue, completion: completion)
            return
        }
        downloadFile(
            config: config,
            credential: credential,
            timeout: timeout,
            completionQueue: completionQueue,
            completion: completion
        )
    }

    public func downloadFile(
        config: S3ConnectionConfig,
        credential: NetworkCredential,
        timeout: Timeout,
        completionQueue: OperationQueue? = nil,
        completion: @escaping (Result<ByteArray, FileAccessError>) -> Void
    ) {
        guard let request = makeSignedRequest(
            config: config,
            method: "GET",
            url: S3Endpoint(config: config).objectURL(),
            credential: credential,
            body: ByteArray(),
            timeout: timeout,
            cachePolicy: .forContent
        ) else {
            finish(.failure(.noInfoAvailable), on: completionQueue, completion: completion)
            return
        }

        performRequest(request, config: config, credential: credential, operation: .get) { result in
            switch result {
            case .success(let responseData):
                self.finish(
                    .success(ByteArray(data: responseData.data)),
                    on: completionQueue,
                    completion: completion
                )
            case .failure(let error):
                Diag.error("Failed to download file [message: \(error.localizedDescription)]")
                self.finish(.failure(error), on: completionQueue, completion: completion)
            }
        }
    }

    public func uploadFile(
        data: ByteArray,
        url prefixedURL: URL,
        credential: NetworkCredential,
        timeout: Timeout,
        onlyIfAbsent: Bool = false,
        completionQueue: OperationQueue? = nil,
        completion: @escaping (Result<Void, FileAccessError>) -> Void
    ) {
        guard let config = S3ConnectionConfig(prefixedURL: prefixedURL) else {
            finish(.failure(.internalError), on: completionQueue, completion: completion)
            return
        }
        uploadFile(
            data: data,
            config: config,
            credential: credential,
            timeout: timeout,
            onlyIfAbsent: onlyIfAbsent,
            completionQueue: completionQueue,
            completion: completion
        )
    }

    public func uploadFile(
        data: ByteArray,
        config: S3ConnectionConfig,
        credential: NetworkCredential,
        timeout: Timeout,
        onlyIfAbsent: Bool = false,
        completionQueue: OperationQueue? = nil,
        completion: @escaping (Result<Void, FileAccessError>) -> Void
    ) {
        guard data.count <= Self.maxUploadBodyBytes else {
            Diag.error("Upload too large [actual: \(data.count), limit: \(Self.maxUploadBodyBytes)]")
            finish(
                .failure(.serverSideError(message: LString.errorS3UploadTooLarge)),
                on: completionQueue,
                completion: completion
            )
            return
        }

        DispatchQueue.global(qos: .userInitiated).async {
            var headers = [S3HeaderName.contentType: "application/octet-stream"]
            if onlyIfAbsent {
                headers[S3HeaderName.ifNoneMatch] = "*"
            }
            guard let request = self.makeSignedRequest(
                config: config,
                method: "PUT",
                url: S3Endpoint(config: config).objectURL(),
                credential: credential,
                body: data,
                timeout: timeout,
                headers: headers
            ) else {
                self.finish(.failure(.noInfoAvailable), on: completionQueue, completion: completion)
                return
            }

            self.performRequest(request, config: config, credential: credential, operation: .put) { result in
                switch result {
                case .success:
                    self.finish(.success(()), on: completionQueue, completion: completion)
                case .failure(let error):
                    Diag.error("Failed to upload file [message: \(error.localizedDescription)]")
                    self.finish(.failure(error), on: completionQueue, completion: completion)
                }
            }
        }
    }

    public func uploadFile(
        data: ByteArray,
        to folder: S3Item,
        fileName: String,
        credential: NetworkCredential,
        timeout: Timeout,
        onlyIfAbsent: Bool = false,
        completionQueue: OperationQueue? = nil,
        completion: @escaping (Result<S3Item, FileAccessError>) -> Void
    ) {
        let newFileItem = folder.appendingFileName(fileName)
        uploadFile(
            data: data,
            config: newFileItem.config,
            credential: credential,
            timeout: timeout,
            onlyIfAbsent: onlyIfAbsent,
            completionQueue: completionQueue
        ) { result in
            switch result {
            case .success:
                completion(.success(newFileItem))
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }

    public func getItems(
        in folder: S3Item,
        credential: NetworkCredential,
        timeout: Timeout,
        completionQueue: OperationQueue,
        completion: @escaping (Result<[S3Item], FileAccessError>) -> Void
    ) {
        let prefix = S3Prefix(serverValue: folder.config.key).value
        listItems(
            folder: folder,
            prefix: prefix,
            continuationToken: nil,
            accumulatedItems: [],
            credential: credential,
            timeout: timeout,
            completionQueue: completionQueue,
            completion: completion
        )
    }
}

private extension S3Manager {
    typealias ResponseData = (response: HTTPURLResponse, data: Data)

    func makeSignedRequest(
        config: S3ConnectionConfig,
        method: String,
        url: URL?,
        credential: NetworkCredential,
        body: ByteArray,
        timeout: Timeout,
        cachePolicy: URLRequest.CachePolicy = .forContent,
        headers: [String: String] = [:]
    ) -> URLRequest? {
        guard let url else {
            Diag.warning("Request URL is missing")
            assertionFailure()
            return nil
        }
        guard let s3Credential = credential.s3Credential else {
            Diag.error("S3 credential missing")
            assertionFailure()
            return nil
        }

        var request = URLRequest(url: url, cachePolicy: cachePolicy, timeout: timeout)
        request.httpMethod = method
        for header in headers {
            request.setValue(header.value, forHTTPHeaderField: header.key)
        }
        if method == "PUT" {
            request.httpBody = body.asData
        }

        let sigV4Credentials = S3SigV4Credentials(
            accessKeyID: s3Credential.accessKeyID,
            secretAccessKey: s3Credential.secretAccessKey,
            sessionToken: s3Credential.sessionToken
        )
        S3SigV4Signer(region: config.region, credentials: sigV4Credentials)
            .sign(&request, body: body)
        return request
    }

    func performRequest(
        _ request: URLRequest,
        config: S3ConnectionConfig,
        credential: NetworkCredential,
        operation: S3Operation,
        completion: @escaping (Result<ResponseData, FileAccessError>) -> Void
    ) {
        guard let url = request.url else {
            Diag.error("Request URL is missing, aborting")
            assertionFailure()
            completion(.failure(.internalError))
            return
        }
        guard let s3Credential = credential.s3Credential else {
            Diag.error("S3 credential is missing, aborting")
            assertionFailure()
            completion(.failure(.noInfoAvailable))
            return
        }

        let urlSession = getURLSession(
            endpoint: config.endpoint,
            accessKeyID: s3Credential.accessKeyID,
            allowUntrustedCertificate: s3Credential.allowUntrustedCertificate
        )
        let task = urlSession.dataTask(with: request) { [weak self] data, response, error in
            guard let self else { return }

            if let error {
                Diag.error("URL request failed [message: \(error.localizedDescription)]")
                completion(.failure(self.makeClientError(error, fileName: url.lastPathComponent)))
                return
            }
            guard let httpResponse = response as? HTTPURLResponse else {
                Diag.error("Server response is not a HTTPURLResponse")
                let message = String.localizedStringWithFormat(
                    LString.errorS3UnexpectedResponseTemplate,
                    "notHttp"
                )
                completion(.failure(.networkError(message: message)))
                return
            }
            let responseData = data ?? Data()
            guard (200...299).contains(httpResponse.statusCode) else {
                let errorMapper = S3ErrorMapper(
                    statusCode: httpResponse.statusCode,
                    responseData: responseData,
                    response: httpResponse,
                    operation: operation,
                    config: config
                )
                let errorCode = errorMapper.errorCode ?? "unknown"
                Diag.error("S3 server error [status: \(httpResponse.statusCode), code: \(errorCode)]")
                completion(.failure(errorMapper.makeFileAccessError()))
                return
            }
            completion(.success((httpResponse, responseData)))
        }

        task.resume()
    }

    func getURLSession(
        endpoint: URL,
        accessKeyID: String,
        allowUntrustedCertificate: Bool
    ) -> URLSession {
        let key = SessionPoolKey(
            endpoint: endpoint,
            accessKeyID: accessKeyID,
            allowUntrustedCertificate: allowUntrustedCertificate
        )
        poolLock.lock()
        defer { poolLock.unlock() }
        if let existingSession = urlSessionPool[key] {
            return existingSession
        }
        let newSession = URLSession(
            configuration: urlSessionConfiguration,
            delegate: S3SessionDelegate(allowUntrustedCertificate: allowUntrustedCertificate),
            delegateQueue: nil
        )
        urlSessionPool[key] = newSession
        return newSession
    }

    func makeClientError(_ error: Error, fileName: String) -> FileAccessError {
        Diag.error("S3 client error [message: \(error.localizedDescription)]")
        guard let urlError = error as? URLError else {
            return FileAccessError.make(
                from: error,
                fileName: fileName,
                fileProvider: .keepassiumS3
            )
        }
        switch urlError.errorCode {
        case NSURLErrorTimedOut:
            return .timeout(fileProvider: .keepassiumS3)
        case NSURLErrorCancelled:
            return .noInfoAvailable
        default:
            return FileAccessError.make(
                from: urlError,
                fileName: fileName,
                fileProvider: .keepassiumS3
            )
        }
    }

    func finish<T>(
        _ result: Result<T, FileAccessError>,
        on completionQueue: OperationQueue?,
        completion: @escaping (Result<T, FileAccessError>) -> Void
    ) {
        (completionQueue ?? .main).addOperation {
            completion(result)
        }
    }
}

private extension S3Manager {
    func listItems(
        folder: S3Item,
        prefix: String,
        continuationToken: String?,
        accumulatedItems: [S3Item],
        credential: NetworkCredential,
        timeout: Timeout,
        completionQueue: OperationQueue,
        completion: @escaping (Result<[S3Item], FileAccessError>) -> Void
    ) {
        let url = S3Endpoint(config: folder.config).listObjectsV2URL(
            prefix: prefix,
            continuationToken: continuationToken
        )

        guard let request = makeSignedRequest(
            config: folder.config,
            method: "GET",
            url: url,
            credential: credential,
            body: ByteArray(),
            timeout: timeout,
            cachePolicy: .forMetaInfo
        ) else {
            finish(.failure(.noInfoAvailable), on: completionQueue, completion: completion)
            return
        }

        performRequest(request, config: folder.config, credential: credential, operation: .list) {
            [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let responseData):
                do {
                    let listResponse = try S3ListResponseParser().parse(data: responseData.data)
                    let pageItems = makeItems(from: listResponse, folder: folder, prefix: prefix)
                    let allItems = accumulatedItems + pageItems
                    if allItems.count > Self.maxListItems {
                        Diag.error("Too many items in S3 prefix [limit: \(Self.maxListItems)]")
                        finish(
                            .failure(.serverSideError(message: LString.errorS3FolderTooLarge)),
                            on: completionQueue,
                            completion: completion
                        )
                        return
                    }
                    if let nextToken = listResponse.nextContinuationToken, nextToken.isNotEmpty {
                        self.listItems(
                            folder: folder,
                            prefix: prefix,
                            continuationToken: nextToken,
                            accumulatedItems: allItems,
                            credential: credential,
                            timeout: timeout,
                            completionQueue: completionQueue,
                            completion: completion
                        )
                    } else {
                        finish(.success(allItems), on: completionQueue, completion: completion)
                    }
                } catch {
                    Diag.error("Failed to parse S3 list response [message: \(error.localizedDescription)]")
                    let message = String.localizedStringWithFormat(
                        LString.errorS3UnexpectedResponseTemplate,
                        error.localizedDescription
                    )
                    finish(
                        .failure(.serverSideError(message: message)),
                        on: completionQueue,
                        completion: completion
                    )
                }
            case .failure(let error):
                Diag.error("Failed to list S3 items [message: \(error.localizedDescription)]")
                finish(.failure(error), on: completionQueue, completion: completion)
            }
        }
    }

    func makeItems(from listResponse: S3ListResponse, folder: S3Item, prefix: String) -> [S3Item] {
        var items = [S3Item]()
        for commonPrefix in listResponse.commonPrefixes {
            items.append(S3Item.folder(prefix: commonPrefix, parentConfig: folder.config))
        }
        for object in listResponse.contents {
            guard object.key != prefix else { continue }
            let itemName = S3ObjectKey(serverValue: object.key)
                .itemName(relativeTo: S3Prefix(serverValue: prefix))
            guard itemName.isNotEmpty, !itemName.hasPrefix(".") else { continue }
            items.append(S3Item.file(
                key: object.key,
                parentPrefix: prefix,
                parentConfig: folder.config,
                size: object.size,
                lastModified: object.lastModified,
                eTag: object.eTag
            ))
        }
        return items
    }
}

private extension S3Manager {
    static func makeFileInfo(from response: HTTPURLResponse, config: S3ConnectionConfig) -> FileInfo {
        let contentLengthString = response.value(forHTTPHeaderField: S3HeaderName.contentLength)
        let lastModifiedString = response.value(forHTTPHeaderField: S3HeaderName.lastModified)
        let eTag = response.value(forHTTPHeaderField: S3HeaderName.eTag)?.strippingSurroundingQuotes()
        let contentLength = contentLengthString.flatMap(Int64.init)
        let lastModifiedDate = Date.parse(httpHeaderValue: lastModifiedString)
        return FileInfo(
            fileName: config.key.split(separator: "/").last.map(String.init) ?? config.key,
            fileSize: contentLength,
            creationDate: nil,
            modificationDate: lastModifiedDate,
            isInTrash: false,
            hash: eTag
        )
    }
}

private final class S3SessionDelegate: NSObject, URLSessionTaskDelegate {
    let allowUntrustedCertificate: Bool

    init(allowUntrustedCertificate: Bool) {
        self.allowUntrustedCertificate = allowUntrustedCertificate
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        let ps = challenge.protectionSpace
        guard ps.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              let serverTrust = ps.serverTrust
        else {
            completionHandler(.performDefaultHandling, nil)
            return
        }

        if allowUntrustedCertificate {
            Diag.debug("Accepting untrusted server certificate (user override)")
            completionHandler(.useCredential, URLCredential(trust: serverTrust))
            return
        }

        var cfError: CFError?
        if !SecTrustEvaluateWithError(serverTrust, &cfError),
           let error = cfError as Error?
        {
            let nsError = error as NSError
            Diag.warning("Server certificate is not valid [details: \(nsError.description)]")
        }
        completionHandler(.performDefaultHandling, nil)
    }
}
