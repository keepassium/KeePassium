//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation

public final class S3DataSource: DataSource {
    func getAccessCoordinator() -> FileAccessCoordinator {
        return PassthroughFileAccessCoordinator()
    }

    public func readFileInfo(
        at url: URL,
        fileProvider: FileProvider?,
        canUseCache: Bool,
        timeout: Timeout,
        queue: OperationQueue,
        completionQueue: OperationQueue,
        completion: @escaping FileOperationCompletion<FileInfo>
    ) {
        assert(fileProvider == .keepassiumS3)
        guard checkNetworkAccess(completionQueue: completionQueue, completion: completion) else {
            return
        }
        guard let credential = getCredential(
            for: url,
            completionQueue: completionQueue,
            completion: completion
        ) else { return }
        S3Manager.shared.getFileInfo(
            url: url,
            credential: credential,
            timeout: timeout,
            completionQueue: completionQueue,
            completion: completion
        )
    }

    public func read(
        _ url: URL,
        fileProvider: FileProvider?,
        timeout: Timeout,
        queue: OperationQueue,
        completionQueue: OperationQueue,
        completion: @escaping FileOperationCompletion<ByteArray>
    ) {
        assert(fileProvider == .keepassiumS3)
        guard checkNetworkAccess(completionQueue: completionQueue, completion: completion) else {
            return
        }
        guard let credential = getCredential(
            for: url,
            completionQueue: completionQueue,
            completion: completion
        ) else { return }

        S3Manager.shared.downloadFile(
            url: url,
            credential: credential,
            timeout: timeout,
            completionQueue: completionQueue,
            completion: completion
        )
    }

    public func write(
        _ data: ByteArray,
        to url: URL,
        fileProvider: FileProvider?,
        timeout: Timeout,
        queue: OperationQueue,
        completionQueue: OperationQueue,
        completion: @escaping FileOperationCompletion<Void>
    ) {
        assert(fileProvider == .keepassiumS3)
        guard checkNetworkAccess(completionQueue: completionQueue, completion: completion) else { return }
        guard let credential = getCredential(
            for: url,
            completionQueue: completionQueue,
            completion: completion
        ) else { return }

        S3Manager.shared.uploadFile(
            data: data,
            url: url,
            credential: credential,
            timeout: timeout,
            completionQueue: completionQueue,
            completion: completion
        )
    }

    private func checkNetworkAccess<T>(
        completionQueue: OperationQueue,
        completion: @escaping FileOperationCompletion<T>,
        line: Int = #line,
    ) -> Bool {
        guard Settings.current.isNetworkAccessAllowed else {
            Diag.error("Network access denied [in line \(line)]")
            completionQueue.addOperation {
                completion(.failure(.networkAccessDenied))
            }
            return false
        }
        return true
    }

    private func getCredential<T>(
        for url: URL,
        completionQueue: OperationQueue,
        completion: @escaping FileOperationCompletion<T>,
        line: Int = #line
    ) -> NetworkCredential? {
        guard let credential = CredentialManager.shared.get(for: url),
              credential.s3Credential != nil
        else {
            Diag.warning("Found no S3 credentials, skipping [in line \(line)]")
            completionQueue.addOperation {
                completion(.failure(.noInfoAvailable))
            }
            return nil
        }
        return credential
    }
}
