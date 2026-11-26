//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation

public final class FileDataProvider {
    public static let defaultTimeoutDuration = URLReference.defaultTimeoutDuration

    fileprivate static let backgroundQueue: OperationQueue = {
        let queue = OperationQueue()
        queue.name = "FileDataProvider"
        queue.qualityOfService = .utility
        queue.maxConcurrentOperationCount = 8
        return queue
    }()

    fileprivate static let coordinatorSyncQueue = DispatchQueue(
        label: "CoordinatorSyncQueue",
        qos: .utility,
        attributes: []
    )
}

extension FileDataProvider {

    internal static func bookmarkFile(
        at fileURL: URL,
        location: URLReference.Location,
        creationHandler: @escaping (URL, URLReference.Location) throws -> URLReference,
        completionQueue: OperationQueue,
        completion: @escaping FileOperationCompletion<URLReference>
    ) {
        let operationQueue = FileDataProvider.backgroundQueue
        let isAccessed = fileURL.startAccessingSecurityScopedResource()
        let dataSource = DataSourceFactory.getDataSource(for: fileURL)
        coordinateFileOperation(
            accessCoordinator: dataSource.getAccessCoordinator(),
            intent: .readingIntent(with: fileURL, options: [.withoutChanges]),
            fileProvider: FileProvider.find(for: fileURL),
            timeout: Timeout(duration: FileDataProvider.defaultTimeoutDuration),
            queue: operationQueue,
            completionQueue: completionQueue,
            onFailure: { completion(.failure($0)) },
            fileOperation: { url in
                assert(operationQueue.isCurrent)
                defer {
                    if isAccessed {
                        fileURL.stopAccessingSecurityScopedResource()
                    }
                }

                do {
                    let fileRef = try creationHandler(url, location)
                    completionQueue.addOperation {
                        completion(.success(fileRef))
                    }
                } catch {
                    Diag.error("Failed to create file reference [message: \(error.localizedDescription)]")
                    let fileAccessError = FileAccessError.make(
                        from: error,
                        fileName: url.lastPathComponent,
                        fileProvider: FileProvider.find(for: url))
                    completionQueue.addOperation {
                        completion(.failure(fileAccessError))
                    }
                }
            }
        )
    }

    public static func readFileInfo(
        _ fileRef: URLReference,
        canUseCache: Bool,
        timeout: Timeout,
        completionQueue: OperationQueue? = nil,
        completion externalCompletion: @escaping (FileOperationResult<FileInfo>) -> Bool
    ) {
        let wrappedCompletion: FileOperationCompletion<FileInfo> = { result in
            let shouldUpdateReference = externalCompletion(result)
            if shouldUpdateReference,
               case let .success(fileInfo) = result
            {
                fileRef.setCachedInfo(fileInfo)
            }
        }

        if canUseCache,
           let fileURL = fileRef.url
        {
            readFileInfo(
                at: fileURL,
                fileProvider: fileRef.fileProvider,
                canUseCache: true,
                timeout: timeout,
                completionQueue: completionQueue,
                completion: wrappedCompletion
            )
            return
        }

        let operationQueue = Self.backgroundQueue
        let completionQueue = completionQueue ?? Self.backgroundQueue
        fileRef.resolveAsync(timeout: timeout, callbackQueue: operationQueue) {
            assert(operationQueue.isCurrent)
            switch $0 {
            case .success(let prefixedFileURL):
                readFileInfo(
                    at: prefixedFileURL,
                    fileProvider: fileRef.fileProvider,
                    canUseCache: canUseCache,
                    timeout: timeout,
                    completionQueue: completionQueue,
                    completion: wrappedCompletion
                )
            case .failure(let fileAccessError):
                Diag.error("Failed to resolve file reference [message: \(fileAccessError.localizedDescription)]")
                completionQueue.addOperation {
                    wrappedCompletion(.failure(fileAccessError))
                }
            }
        }
    }

    public static func readFileInfo(
        at fileURL: URL,
        fileProvider: FileProvider?,
        canUseCache: Bool,
        timeout: Timeout,
        completionQueue: OperationQueue? = nil,
        completion: @escaping FileOperationCompletion<FileInfo>
    ) {
        let operationQueue = FileDataProvider.backgroundQueue
        let completionQueue = completionQueue ?? FileDataProvider.backgroundQueue
        guard fileProvider?.isAllowed ?? true else {
            completionQueue.addOperation { completion(.failure(.managedAccessDenied)) }
            return
        }

        let isAccessed = fileURL.startAccessingSecurityScopedResource()
        let dataSource = DataSourceFactory.getDataSource(for: fileURL)
        coordinateFileOperation(
            accessCoordinator: dataSource.getAccessCoordinator(),
            intent: .readingIntent(with: fileURL, options: [.resolvesSymbolicLink, .withoutChanges]),
            fileProvider: fileProvider,
            timeout: timeout,
            queue: operationQueue,
            completionQueue: completionQueue,
            onFailure: { completion(.failure($0)) },
            fileOperation: { coordinatedURL in
                assert(operationQueue.isCurrent)
                defer {
                    if isAccessed {
                        fileURL.stopAccessingSecurityScopedResource()
                    }
                }

                dataSource.readFileInfo(
                    at: coordinatedURL,
                    fileProvider: fileProvider,
                    canUseCache: canUseCache,
                    timeout: timeout,
                    queue: operationQueue,
                    completionQueue: completionQueue,
                    completion: completion
                )
            }
        )
    }

    public static func read(
        _ fileRef: URLReference,
        queue: OperationQueue? = nil,
        timeout: Timeout,
        completionQueue: OperationQueue? = nil,
        completion: @escaping FileOperationCompletion<ByteArray>
    ) {
        let operationQueue = queue ?? FileDataProvider.backgroundQueue
        let completionQueue = completionQueue ?? FileDataProvider.backgroundQueue
        fileRef.resolveAsync(timeout: timeout, callbackQueue: operationQueue) {
            assert(operationQueue.isCurrent)
            switch $0 {
            case .success(let prefixedFileURL):
                read(
                    prefixedFileURL,
                    fileProvider: fileRef.fileProvider,
                    queue: operationQueue,
                    timeout: timeout,
                    completionQueue: completionQueue,
                    completion: completion
                )
            case .failure(let fileAccessError):
                Diag.error("Failed to resolve file reference [message: \(fileAccessError.localizedDescription)]")
                completionQueue.addOperation {
                    completion(.failure(fileAccessError))
                }
            }
        }
    }

    public static func read(
        _ fileURL: URL,
        fileProvider: FileProvider?,
        queue: OperationQueue? = nil,
        timeout: Timeout,
        completionQueue: OperationQueue? = nil,
        completion: @escaping FileOperationCompletion<ByteArray>
    ) {
        let operationQueue = queue ?? FileDataProvider.backgroundQueue
        let completionQueue = completionQueue ?? FileDataProvider.backgroundQueue
        guard fileProvider?.isAllowed ?? true else {
            completionQueue.addOperation { completion(.failure(.managedAccessDenied)) }
            return
        }

        let isAccessed = fileURL.startAccessingSecurityScopedResource()
        let dataSource = DataSourceFactory.getDataSource(for: fileURL)
        coordinateFileOperation(
            accessCoordinator: dataSource.getAccessCoordinator(),
            intent: .readingIntent(with: fileURL, options: [.forUploading]),
            fileProvider: fileProvider,
            timeout: timeout,
            queue: operationQueue,
            completionQueue: completionQueue,
            onFailure: { completion(.failure($0)) },
            fileOperation: { coordinatedURL in
                assert(operationQueue.isCurrent)
                defer {
                    if isAccessed {
                        fileURL.stopAccessingSecurityScopedResource()
                    }
                }
                dataSource.read(
                    coordinatedURL,
                    fileProvider: fileProvider,
                    timeout: timeout,
                    queue: operationQueue,
                    completionQueue: completionQueue,
                    completion: completion
                )
            }
        )
    }

    public static func write(
        _ data: ByteArray,
        to fileURL: URL,
        fileProvider: FileProvider?,
        queue: OperationQueue? = nil,
        timeout: Timeout,
        completionQueue: OperationQueue? = nil,
        completion: @escaping (Result<Void, FileAccessError>) -> Void
    ) {
        let operationQueue = queue ?? FileDataProvider.backgroundQueue
        let completionQueue = completionQueue ?? FileDataProvider.backgroundQueue
        guard fileProvider?.isAllowed ?? true else {
            completionQueue.addOperation { completion(.failure(.managedAccessDenied)) }
            return
        }

        let isAccessed = fileURL.startAccessingSecurityScopedResource()
        let dataSource = DataSourceFactory.getDataSource(for: fileURL)
        coordinateFileOperation(
            accessCoordinator: dataSource.getAccessCoordinator(),
            intent: .writingIntent(with: fileURL, options: [.forMerging]),
            fileProvider: fileProvider,
            timeout: timeout,
            queue: operationQueue,
            completionQueue: completionQueue,
            onFailure: { completion(.failure($0)) },
            fileOperation: { coordintedURL in
                assert(operationQueue.isCurrent)
                defer {
                    if isAccessed {
                        fileURL.stopAccessingSecurityScopedResource()
                    }
                }
                dataSource.write(
                    data,
                    to: coordintedURL,
                    fileProvider: fileProvider,
                    timeout: timeout,
                    queue: operationQueue,
                    completionQueue: completionQueue,
                    completion: completion
                )
            }
        )
    }
}

extension FileDataProvider {
    private final class FirstClaim: @unchecked Sendable {
        private let lock = NSLock()
        private var isClaimed = false
        func tryClaim() -> Bool {
            lock.lock()
            defer { lock.unlock() }
            if isClaimed {
                return false
            }
            isClaimed = true
            return true
        }
    }

    private static func coordinateFileOperation(
        accessCoordinator: FileAccessCoordinator,
        intent: NSFileAccessIntent,
        fileProvider: FileProvider?,
        timeout: Timeout,
        queue: OperationQueue,
        completionQueue: OperationQueue,
        onFailure: @escaping (FileAccessError) -> Void,
        fileOperation: @escaping (URL) -> Void
    ) {
        let claim = FirstClaim()
        coordinatorSyncQueue.asyncAfter(deadline: timeout.deadline) {
            guard claim.tryClaim() else {
                return
            }
            accessCoordinator.cancel()
            completionQueue.addOperation {
                Diag.error("File coordination timed out")
                onFailure(.timeout(fileProvider: fileProvider))
            }
        }

        accessCoordinator.coordinate(with: [intent], queue: queue) { coordinatorError in
            assert(queue.isCurrent)
            guard claim.tryClaim() else {
                Diag.debug("File coordination timed out")
                return
            }

            if let coordinatorError {
                completionQueue.addOperation {
                    let nsError = coordinatorError as NSError
                    Diag.error("File coordination failed [message: \(nsError.debugDescription)]")
                    onFailure(FileAccessError.make(
                        from: nsError,
                        fileName: intent.url.lastPathComponent,
                        fileProvider: fileProvider))
                }
                return
            }

            Diag.verbose("Starting coordinated file access")
            fileOperation(intent.url)
            Diag.verbose("Coordinated file access finished")
        }
    }
}
