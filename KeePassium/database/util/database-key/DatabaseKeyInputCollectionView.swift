//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import UIKit

final class DatabaseKeyInputCollectionView: UICollectionView {
    override func layoutSubviews() {
        super.layoutSubviews()
        centerContentVertically()
    }

    private func centerContentVertically() {
        let systemTopInset = adjustedContentInset.top - contentInset.top
        let systemBottomInset = adjustedContentInset.bottom - contentInset.bottom
        let availableHeight = bounds.height - systemTopInset - systemBottomInset
        let navigationBarAdjustment = systemTopInset / 2
        let verticalInset = max(0, (availableHeight - contentSize.height) / 2 - navigationBarAdjustment)
        if abs(contentInset.top - verticalInset) < 1 {
            return
        }

        contentInset.top = verticalInset
        verticalScrollIndicatorInsets.top = verticalInset

        if verticalInset > 0,
           !isDragging,
           !isDecelerating
        {
            setContentOffset(
                CGPoint(x: contentOffset.x, y: -adjustedContentInset.top),
                animated: false
            )
        }
    }
}
