//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

struct ProgressPresentationState {
    var progress: ProgressEx?
    var minimumHeight: CGFloat = 0
}

extension DatabaseKeyInputVC {
    var isProgressShown: Bool { _presentationMode.isInProgress }

    var isProgressSuccessShown: Bool { _presentationMode.isDone }

    func startProgress(animated: Bool) {
        guard !_presentationMode.isInProgress else {
            assertionFailure("Progress is already shown")
            return
        }
        setPresentationMode(.compact(isDone: false), animated: animated)

        let task = DispatchWorkItem { [weak self] in
            self?.setPresentationMode(.full(isDone: false), animated: true)
        }
        _switchToFullProgressTask = task
        DispatchQueue.main.asyncAfter(
            deadline: .now() + ProgressPresentationMode.compactToFullDelay,
            execute: task)
    }

    func updateProgress(with progress: ProgressEx) {
        _progressPresentation.progress = progress
        switch _presentationMode {
        case .idle:
            assertionFailure("Unexpected progress update when idle")
            return
        case .full(isDone: false):
            if let indexPath = _dataSource.indexPath(for: .keyForm(.progress)),
               let cell = _collectionView.cellForItem(at: indexPath) as? ProgressCell
            {
                cell.update(with: progress)
            }
            refresh()
        case .compact, .full(isDone: true):
            return
        }
    }

    func finishProgress(showsSuccess: Bool, completion: @escaping () -> Void) {
        cancelPendingSwitchToFull()
        guard showsSuccess else {
            completion()
            return
        }

        switch _presentationMode {
        case .idle:
            assertionFailure("Cannot finish without starting")
        case .compact:
            setPresentationMode(.compact(isDone: true), animated: true)
        case .full:
            setPresentationMode(.full(isDone: true), animated: true)
        }
        DispatchQueue.main.asyncAfter(
            deadline: .now() + ProgressPresentationMode.successDisplayDuration,
            execute: completion
        )
    }

    func stopProgress(animated: Bool) {
        cancelPendingSwitchToFull()
        setPresentationMode(.idle, animated: animated)
    }
}

extension DatabaseKeyInputVC {
    internal var _isProgressCancellable: Bool {
        _progressPresentation.progress?.isCancellable ?? false
    }

    internal func _makeProgressItems() -> [Item]? {
        switch _presentationMode {
        case .idle, .compact(isDone: false):
            return nil
        case .full,
             .compact(isDone: true):
            return [.keyForm(.progress)]
        }
    }

    internal func _makeProgressButtonConfig() -> ButtonCell.Config {
        switch _presentationMode {
        case .idle:
            assertionFailure("Subclass should handle the idle state")
            return ButtonCell.Config(title: LString.actionCancel, style: .tinted, isEnabled: false)
        case .compact(let isDone):
            return ButtonCell.Config(
                title: isDone ? LString.Progress.done : _progressStatusText,
                style: .tinted,
                isEnabled: _isProgressCancellable && !isDone,
                showsActivityIndicator: !isDone,
                handler: { [weak self] in self?._cancelProgress() }
            )
        case .full(let isDone):
            return ButtonCell.Config(
                title: isDone ? LString.Progress.done : LString.actionCancel,
                style: .tinted,
                isEnabled: _isProgressCancellable && !isDone,
                handler: { [weak self] in self?._cancelProgress() }
            )
        }
    }

    internal func _cancelProgress() {
        guard _presentationMode.isInProgress,
              let progress = _progressPresentation.progress,
              progress.isCancellable
        else { return }
        _didPressCancel(progress: progress)
    }

    internal func _makeProgressCellConfig() -> ProgressCell.Config {
        if _presentationMode.isDone {
            return ProgressCell.Config(
                title: _successTitle,
                minimumHeight: _progressPresentation.minimumHeight,
                progress: _progressPresentation.progress,
                isSuccess: true,
                successSymbol: _successSymbol
            )
        }
        return ProgressCell.Config(
            title: _progressPresentation.progress?.localizedDescription ?? _progressDefaultTitle,
            minimumHeight: _progressPresentation.minimumHeight,
            progress: _progressPresentation.progress
        )
    }
}

extension DatabaseKeyInputVC {
    private func setPresentationMode(_ mode: ProgressPresentationMode, animated: Bool) {
        guard mode != _presentationMode else { return }
        let oldMode = _presentationMode
        _presentationMode = mode

        if oldMode == .idle {
            _errorState = nil
            UIAccessibility.post(notification: .announcement, argument: _progressStatusText)
        }

        navigationItem.setHidesBackButton(mode.isInProgress, animated: animated)
        _didChangePresentationMode()
        switch _presentationMode {
        case .idle:
            _progressPresentation = ProgressPresentationState()
        case .compact(isDone: false):
            _progressPresentation.minimumHeight = getCurrentContentHeight()
        case .full(isDone: false):
            _progressPresentation.minimumHeight = getCurrentContentHeight()

            _applySnapshot(animated: animated)
            _moveAccessibilityFocus(to: .keyForm(.progress))
            return
        case .compact(isDone: true), .full(isDone: true):
            UIAccessibility.post(notification: .announcement, argument: LString.Progress.done)
        }
        _applySnapshot(animated: animated)
    }

    private func cancelPendingSwitchToFull() {
        _switchToFullProgressTask?.cancel()
        _switchToFullProgressTask = nil
    }

    private func getCurrentContentHeight() -> CGFloat {
        view.layoutIfNeeded()
        let snapshot = _dataSource.snapshot()
        guard let sectionIndex = snapshot.sectionIdentifiers.firstIndex(of: _progressContentSection) else {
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
