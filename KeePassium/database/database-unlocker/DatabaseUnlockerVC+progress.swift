//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

extension DatabaseUnlockerVC {
    func setPresentationMode(_ mode: DatabaseUnlockerPresentationMode, animated: Bool) {
        guard mode != _presentationMode else { return }
        let oldMode = _presentationMode
        _presentationMode = mode

        if oldMode == .idle {
            _errorState = nil
            UIAccessibility.post(notification: .announcement, argument: LString.statusUnlockingDatabase)
        }

        navigationItem.setHidesBackButton(mode.isUnlocking, animated: animated)
        switch _presentationMode {
        case .idle:
            _progressPresentation = ProgressPresentation()
        case .compact(isDone: false):
            _progressPresentation.minimumHeight = getCurrentContentHeight()
        case .full(isDone: false):
            _progressPresentation.minimumHeight = getCurrentContentHeight()

            _applySnapshot(animated: animated)
            _moveAccessibilityFocus(to: .progress)
            return
        case .compact(isDone: true), .full(isDone: true):
            UIAccessibility.post(notification: .announcement, argument: LString.Progress.done)
        }
        _applySnapshot(animated: animated)
    }

    func updateProgressView(with progress: ProgressEx) {
        _progressPresentation.progress = progress
        switch _presentationMode {
        case .idle:
            assertionFailure("Unexpected progress update when idle")
            return
        case .full(isDone: false):
            if let indexPath = _dataSource.indexPath(for: .progress),
               let cell = _collectionView.cellForItem(at: indexPath) as? ProgressCell
            {
                cell.update(with: progress)
            }
            refresh()
        case .compact, .full(isDone: true):
            return
        }
    }

    private func getCurrentContentHeight() -> CGFloat {
        view.layoutIfNeeded()
        let snapshot = _dataSource.snapshot()
        guard let sectionIndex = snapshot.sectionIdentifiers.firstIndex(of: .content) else {
            return 0
        }

        let layout = _collectionView.collectionViewLayout
        var contentFrame: CGRect?
        for itemIndex in 0..<_collectionView.numberOfItems(inSection: sectionIndex) {
            let indexPath = IndexPath(item: itemIndex, section: sectionIndex)
            guard let itemFrame = layout.layoutAttributesForItem(at: indexPath)?.frame else {
                continue
            }
            contentFrame = contentFrame?.union(itemFrame) ?? itemFrame
        }
        return contentFrame?.height ?? 0
    }
}
