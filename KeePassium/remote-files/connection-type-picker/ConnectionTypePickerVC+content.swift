//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib

extension ConnectionTypePickerVC {
    internal func _isConnectionAllowed(_ connectionType: RemoteConnectionType) -> Bool {
        connectionType.fileProvider.isAllowed
    }

    internal func _isConnectionEnabled(_ connectionType: RemoteConnectionType) -> Bool {
        return !_isBusy && _isConnectionAllowed(connectionType)
    }

    internal func _isSelectableCell(at indexPath: IndexPath) -> Bool {
        switch _dataSource.itemIdentifier(for: indexPath) {
        case let .service(_, status):
            return status.isAllowed && !status.isBusy
        case let .remoteConnection(_, status):
            return status.isAllowed && !status.isBusy
        case let .localStorage(status):
            return status.isAllowed && !status.isBusy
        case let .systemPicker(status):
            return status.isAllowed && !status.isBusy
        case .none:
            assertionFailure("Unexpected item type")
            return false
        }
    }

    internal func _toggleExpanded(_ item: Item, section: Section) {
        var snapshot = _dataSource.snapshot(for: section)
        guard snapshot.contains(item) else { return }
        if snapshot.isExpanded(item) {
            snapshot.collapse([item])
            _expandedItems.remove(item)
        } else {
            snapshot.expand([item])
            _expandedItems.insert(item)
        }
        _dataSource.apply(snapshot, to: section)
    }
}

extension ConnectionTypePickerVC {

    internal func _applySnapshot(animated: Bool) {
        var areAllSectionsEmpty = true
        if let localStorageSectionSnapshot = makeLocalStorageSection() {
            areAllSectionsEmpty = areAllSectionsEmpty && localStorageSectionSnapshot.items.isEmpty
            _dataSource.apply(
                localStorageSectionSnapshot,
                to: Section.localStorage(
                    header: nil,
                    footer: nil
                )
            )
        }
        if let remoteStorageSectionSnapshot = makeRemoteConnectionsSection() {
            areAllSectionsEmpty = areAllSectionsEmpty && remoteStorageSectionSnapshot.items.isEmpty
            _dataSource.apply(
                remoteStorageSectionSnapshot,
                to: Section.remoteConnections(
                    header: LString.directConnectionTitle,
                    footer: LString.directConnectionDescription
                )
            )
        }
        if let otherLocationsSectionSnapshot = makeOtherLocationsSection() {
            areAllSectionsEmpty = areAllSectionsEmpty && otherLocationsSectionSnapshot.items.isEmpty
            _dataSource.apply(
                otherLocationsSectionSnapshot,
                to: Section.localStorage(
                    header: nil,
                    footer: LString.integrationViaFilesAppDescription
                )
            )
        }

        if areAllSectionsEmpty {
            contentUnavailableConfiguration = makeContentUnavailableConfiguration()
            let emptySnapshot = Snapshot()
            _dataSource.apply(emptySnapshot, animatingDifferences: animated)
        } else {
            contentUnavailableConfiguration = nil
        }
    }

    private func makeLocalStorageSection() -> SectionSnapshot? {
        let areOtherLocationsAllowed = ManagedAppConfig.shared.areSystemFileProvidersAllowed
        guard showsOtherLocations && areOtherLocationsAllowed else {
            return nil
        }
        var sectionSnapshot = SectionSnapshot()
        let status = Item.Status(isAllowed: areOtherLocationsAllowed, isBusy: _isBusy, needsPremium: false)
        sectionSnapshot.append([.localStorage(status: status)])
        return sectionSnapshot
    }

    private func makeOtherLocationsSection() -> SectionSnapshot? {
        guard !ProcessInfo.isRunningOnMac else {
            return nil
        }
        let areOtherLocationsAllowed = ManagedAppConfig.shared.areSystemFileProvidersAllowed
        guard showsOtherLocations && areOtherLocationsAllowed else {
            return nil
        }
        var sectionSnapshot = SectionSnapshot()
        let status = Item.Status(isAllowed: areOtherLocationsAllowed, isBusy: _isBusy, needsPremium: false)
        sectionSnapshot.append([.systemPicker(status: status)])
        return sectionSnapshot
    }

    private func makeRemoteConnectionsSection() -> SectionSnapshot? {
        var remoteSectionSnapshot = SectionSnapshot()
        for service in RemoteConnectionType.Service.allCases {
            let allowedConnections = RemoteConnectionType.allValues
                .filter { service.contains(connectionType: $0) }
                .filter { _isConnectionAllowed($0) }

            appendServiceConnections(
                service: service,
                connections: allowedConnections,
                to: &remoteSectionSnapshot
            )

        }
        if remoteSectionSnapshot.items.isEmpty {
            return nil
        } else {
            return remoteSectionSnapshot
        }
    }

    private func appendServiceConnections(
        service: RemoteConnectionType.Service,
        connections: [RemoteConnectionType],
        to sectionSnapshot: inout SectionSnapshot
    ) {
        guard connections.count > 0 else { return }

        if connections.count == 1,
           let theOnlyConnection = connections.first
        {
            let theOnlyConnectionItem = Item.remoteConnection(
                theOnlyConnection,
                status: Item.Status(
                    isAllowed: _isConnectionAllowed(theOnlyConnection),
                    isBusy: _isBusy,
                    needsPremium: theOnlyConnection.isPremiumUpgradeRequired
                )
            )
            sectionSnapshot.append([theOnlyConnectionItem])
            return
        }

        let serviceItem = Item.service(
            service: service,
            status: .init(
                isAllowed: connections.contains(where: { _isConnectionAllowed($0) }),
                isBusy: _isBusy,
                needsPremium: false
            )
        )
        sectionSnapshot.append([serviceItem])
        let connectionItems = connections.map { connectionType in
            Item.remoteConnection(connectionType, status: Item.Status(
                isAllowed: _isConnectionAllowed(connectionType),
                isBusy: _isBusy,
                needsPremium: connectionType.isPremiumUpgradeRequired
            ))
        }
        sectionSnapshot.append(connectionItems, to: serviceItem)

        let isExpanded = _expandedItems.contains(where: {
            if case let .service(serviceInfo, _) = $0 {
                return serviceInfo == service
            } else {
                return false
            }
        })
        if isExpanded {
            sectionSnapshot.expand([serviceItem])
        }
    }

    private func makeContentUnavailableConfiguration() -> UIContentUnavailableConfiguration {
        var config = UIContentUnavailableConfiguration.empty()
        config.text = LString.Error.storageAccessDeniedByOrg
        config.textProperties.color = .placeholderText
        config.image = .symbol(.managedParameter)
        config.imageProperties.maximumSize = CGSize(width: 0, height: 64)
        config.imageProperties.tintColor = .placeholderText
        return config
    }
}
