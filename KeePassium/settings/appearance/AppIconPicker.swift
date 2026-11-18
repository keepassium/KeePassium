//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import KeePassiumLib
import UIKit

final class AppIconPicker: BaseListViewController<AppIconPicker.Section, AppIcon> {
    protocol Delegate: AnyObject {
        func didSelectIcon(_ appIcon: AppIcon, in appIconPicker: AppIconPicker)
    }

    enum Section: ListSection {
        case icons

        var header: String? { nil }
        var footer: String? { nil }
    }

    weak var delegate: Delegate?

    private let appIcons: [AppIcon] = {
        switch BusinessModel.type {
        case .freemium:
            return [AppIcon.classicFree] + AppIcon.allCustom
        case .prepaid:
            return [AppIcon.classicPro, AppIcon.classicFree] + AppIcon.allCustom
        }
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = LString.appearanceAppIconTitle
    }

    override func refresh() {
        var snapshot = NSDiffableDataSourceSnapshot<Section, AppIcon>()
        snapshot.appendSections([.icons])
        snapshot.appendItems(appIcons)
        snapshot.reconfigureItems(appIcons)
        _dataSource.apply(snapshot, animatingDifferences: false)
    }

    override func _dequeueCell(
        for item: AppIcon,
        at indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell? {
        let isCurrent = UIApplication.shared.alternateIconName == item.key
        let config = BasicCell.Config(
            title: item.name,
            image: UIImage(named: item.asset),
            fixedAccessories: isCurrent ? [.checkmark()] : [],
            handler: { [weak self] in
                guard let self else { return }
                delegate?.didSelectIcon(item, in: self)
            }
        )
        let cell = collectionView.dequeueConfiguredReusableCell(
            using: _basicCellRegistration,
            for: indexPath,
            item: config
        )
        if isCurrent {
            cell.accessibilityTraits.insert(.selected)
        } else {
            cell.accessibilityTraits.remove(.selected)
        }
        return cell
    }
}
