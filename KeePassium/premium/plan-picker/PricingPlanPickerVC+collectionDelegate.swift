//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import UIKit

extension PricingPlanPickerVC: UICollectionViewDelegate {
    func collectionView(
        _ collectionView: UICollectionView,
        shouldHighlightItemAt indexPath: IndexPath
    ) -> Bool {
        return isPlanItem(at: indexPath)
    }

    func collectionView(
        _ collectionView: UICollectionView,
        shouldSelectItemAt indexPath: IndexPath
    ) -> Bool {
        return isPlanItem(at: indexPath)
    }

    func collectionView(
        _ collectionView: UICollectionView,
        canFocusItemAt indexPath: IndexPath
    ) -> Bool {
        guard let item = _dataSource.itemIdentifier(for: indexPath) else { return false }
        switch item {
        case .plan, .benefitsToggle, .cta, .restore:
            return true
        case .hero, .benefit, .status, .footer:
            return false
        }
    }

    func collectionView(
        _ collectionView: UICollectionView,
        shouldDeselectItemAt indexPath: IndexPath
    ) -> Bool {
        return false
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard let item = _dataSource.itemIdentifier(for: indexPath),
              case let .plan(productID) = item
        else {
            return
        }
        _setSelectedPlan(productID: productID, animated: true)
    }

    private func isPlanItem(at indexPath: IndexPath) -> Bool {
        guard let item = _dataSource.itemIdentifier(for: indexPath) else { return false }
        switch item {
        case .plan:
            return true
        default:
            return false
        }
    }
}
