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
    private static let cancelCountConsideredUnresponsive = 3

    internal func _addKeyFile() {
        delegate?.didPressSelectKeyFile(at: getAdvancedOptionsPopoverAnchor(), in: self)
    }

    internal func _addHardwareKey() {
        delegate?.didPressSelectHardwareKey(at: getAdvancedOptionsPopoverAnchor(), in: self)
    }

    internal func _cancelProgress() {
        guard _presentationMode.isUnlocking,
              _progressPresentation.isCancellable
        else { return }

        _progressPresentation.cancelPressCount += 1
        let action: ProgressOverlay.CancelAction
        if _progressPresentation.cancelPressCount >= Self.cancelCountConsideredUnresponsive {
            action = .repeatedCancel
            _progressPresentation.cancelPressCount = 0
        } else {
            action = .cancel
        }
        delegate?.didPressCancelAction(action, in: self)
    }

    internal func _performUnlockIfPossible() {
        if _presentationMode.isUnlocking { return }

        Watchdog.shared.restart()
        view.endEditing(true)
        delegate?.didPressUnlock(in: self)
    }

    private func getAdvancedOptionsPopoverAnchor() -> PopoverAnchor {
        for indexPath in _collectionView.indexPathsForVisibleItems {
            if case .advancedOptions = _dataSource.itemIdentifier(for: indexPath),
               let cell = _collectionView.cellForItem(at: indexPath) as? AdvancedOptionsCell
            {
                return cell.asPopoverAnchor
            }
        }
        return _collectionView.asPopoverAnchor
    }
}
