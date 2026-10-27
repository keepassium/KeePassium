//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib

extension ConnectionTypePickerVC {
    final class Cell: UICollectionViewListCell, InteractiveCell {
        typealias Handler = () -> Void
        var handler: Handler?

        override var keyCommands: [UIKeyCommand]? {[
            UIKeyCommand(input: "\r", modifierFlags: [], action: #selector(didPressPrimaryAction)),
            UIKeyCommand(input: " ", modifierFlags: [], action: #selector(didPressPrimaryAction)),
        ]}

        @objc private func didPressPrimaryAction(_ sender: Any) {
            Watchdog.shared.restart()
            performPrimaryAction()
        }

        func performPrimaryAction() {
            handler?()
        }

        var canBeHighlighted: Bool {
            handler != nil
        }
    }

    internal func _makeCellRegistration() -> UICollectionView.CellRegistration<Cell, Item> {
        return UICollectionView.CellRegistration<Cell, Item> {
            [weak self] cell, _, item in
            guard let self else { return }

            cell.accessibilityTraits = [.button]
            if item.status.isEnabled {
                cell.handler = { [weak self] in
                    self?._handlePrimaryAction(for: item)
                }
            } else {
                cell.handler = nil
            }
            switch item {
            case let .service(service, status):
                configureServiceCell(
                    cell,
                    service: service,
                    status: status
                )
            case let .remoteConnection(connectionType, status):
                configureConnectionTypeCell(
                    cell,
                    connectionType: connectionType,
                    status: status
                )
            case let .localStorage(status):
                configureSystemPickerCell(
                    cell,
                    title: LString.titleLocalStorage,
                    subtitle: nil,
                    symbol: FileProvider.getLocalStorageIconSymbol(scope: .forDrive),
                    status: status
                )
            case let .systemPicker(status):
                assert(!ProcessInfo.isRunningOnMac, "Should be hidden on macOS")
                configureSystemPickerCell(
                    cell,
                    title: LString.connectionTypeOtherLocations,
                    subtitle: nil,
                    symbol: .folder,
                    status: status
                )
            }
        }
    }
}

extension ConnectionTypePickerVC {
    private func configureServiceCell(
        _ cell: Cell,
        service: RemoteConnectionType.Service,
        status: Item.Status
    ) {
        let isEnabled = status.isAllowed && !status.isBusy
        var content = UIListContentConfiguration.cell()
        var accessories = [UICellAccessory]()
        content.text = service.description
        content.textProperties.font = .preferredFont(forTextStyle: .body)
        content.image = .symbol(service.iconSymbol)

        if status.isAllowed {
            accessories.append(.outlineDisclosure(options: .init(
                tintColor: isEnabled ? .systemTint : .disabledText
            )))
        } else {
            content.secondaryText = LString.Error.storageAccessDeniedByOrg
        }
        if isEnabled {
            content.imageProperties.tintColor = .systemTint
            content.textProperties.color = .label
            content.secondaryTextProperties.color = .secondaryLabel
        } else {
            content.imageProperties.tintColor = .disabledText
            content.textProperties.color = .disabledText
            content.secondaryTextProperties.color = .disabledText
            cell.accessibilityTraits.insert(.notEnabled)
        }
        cell.contentConfiguration = content

        if status.needsPremium {
            accessories.append(.premiumFeatureIndicator())
        }
        cell.accessories = accessories
    }

    private func configureConnectionTypeCell(
        _ cell: Cell,
        connectionType: RemoteConnectionType,
        status: Item.Status
    ) {
        var content = UIListContentConfiguration.cell()
        if status.isAllowed {
            content.text = connectionType.description
            content.secondaryText = connectionType.subtitle
        } else {
            let title = [connectionType.description, connectionType.subtitle]
                .compactMap { $0 }
                .joined(separator: " — ")
            content.text = title
            content.secondaryText = LString.Error.storageAccessDeniedByOrg
        }
        content.textProperties.font = .preferredFont(forTextStyle: .body)
        content.image = .symbol(connectionType.iconSymbol)
        let isEnabled = status.isAllowed && !status.isBusy
        if isEnabled {
            content.textProperties.color = .label
            content.secondaryTextProperties.color = .secondaryLabel
            content.imageProperties.tintColor = .systemTint
        } else {
            content.textProperties.color = .disabledText
            content.secondaryTextProperties.color = .disabledText
            content.imageProperties.tintColor = .disabledText
            cell.accessibilityTraits.insert(.notEnabled)
        }
        cell.contentConfiguration = content
        cell.applyStandardIndentation()

        var accessories: [UICellAccessory] = []
        if status.needsPremium {
            accessories.append(.premiumFeatureIndicator())
        } else {
            accessories.append(.disclosureIndicator())
        }
        cell.accessories = accessories
    }

    private func configureSystemPickerCell(
        _ cell: Cell,
        title: String,
        subtitle: String?,
        symbol: SymbolName?,
        status: Item.Status
    ) {
        var content = UIListContentConfiguration.cell()
        content.text = title
        content.secondaryText = subtitle
        content.image = .symbol(symbol)
        if !status.isAllowed {
            content.secondaryText = LString.Error.storageAccessDeniedByOrg
        }
        let isEnabled = status.isAllowed && !status.isBusy
        if isEnabled {
            content.textProperties.color = .label
            content.secondaryTextProperties.color = .secondaryLabel
            content.imageProperties.tintColor = .systemTint
        } else {
            content.textProperties.color = .disabledText
            content.secondaryTextProperties.color = .disabledText
            content.imageProperties.tintColor = .disabledText
            cell.accessibilityTraits.insert(.notEnabled)
        }
        cell.contentConfiguration = content
        cell.accessories = [.disclosureIndicator()]
    }
}
