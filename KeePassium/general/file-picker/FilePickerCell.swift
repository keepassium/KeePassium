//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib

class FilePickerCell: SelectableCollectionViewListCell {

    private let activityIndicator = UIActivityIndicatorView(style: .medium)

    func configure(with item: FilePickerItem.FileInfo, accessories: [UICellAccessory]?) {
        var config = UIListContentConfiguration.cell()
        config.text = item.fileName
        config.textProperties.numberOfLines = 1

        if let errorMessage = item.errorMessage {
            config.secondaryText = errorMessage
            config.secondaryTextProperties.color = .errorMessage
        } else {
            config.secondaryText = item.modifiedDate?.formatted(date: .long, time: .standard)
                ?? "…"
            config.secondaryTextProperties.color = .secondaryLabel
        }
        config.image = .symbol(item.iconSymbol)
        config.imageProperties.reservedLayoutSize = CGSize(width: 40, height: 40)

        #if targetEnvironment(macCatalyst)
        config.directionalLayoutMargins.top = 12
        config.directionalLayoutMargins.bottom = 12
        config.textToSecondaryTextVerticalPadding = 2
        #endif
        self.contentConfiguration = config

        var newAccessories = accessories ?? []
        if item.isBusy {
            activityIndicator.startAnimating()
            let spinnerAccessory = UICellAccessory.customView(
                configuration: .init(customView: activityIndicator, placement: .trailing())
            )
            newAccessories.insert(spinnerAccessory, at: 0)
        }
        UIView.performWithoutAnimation {
            self.accessories = newAccessories
        }
    }
}
