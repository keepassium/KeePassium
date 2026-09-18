//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
// 
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import KeePassiumLib

protocol FileInfoReloaderDelegate: AnyObject {
    func fileInfoDidChange(in reloader: FileInfoReloader, allFinished: Bool)
}

final class FileInfoReloader {
    weak var delegate: FileInfoReloaderDelegate?

    private var trackedRefs = [URLReference]()

    private var isNotificationScheduled = false

    func start(_ refs: [URLReference]) {
        trackedRefs = refs
        for ref in trackedRefs {
            ref.addObserver(self)
            if ref.isRefreshingInfo {
                continue
            }
            ref.refreshInfo { result in
                switch result {
                case .success:
                    break
                case .failure(let fileAccessError):
                    Diag.warning("Failed to get file info [reason: \(fileAccessError.localizedDescription)]")
                }
            }
        }
    }
}

extension FileInfoReloader: URLReferenceObserver {
    func urlReferenceDidChangeState(_ ref: URLReference, isRefreshing: Bool) {
        assert(Thread.isMainThread)
        guard !isNotificationScheduled,
              !isRefreshing,
              trackedRefs.contains(where: { $0.runtimeUUID == ref.runtimeUUID })
        else { return }

        isNotificationScheduled = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            isNotificationScheduled = false
            let allFinished = !trackedRefs.contains { $0.isRefreshingInfo }
            delegate?.fileInfoDidChange(in: self, allFinished: allFinished)
        }
    }
}
