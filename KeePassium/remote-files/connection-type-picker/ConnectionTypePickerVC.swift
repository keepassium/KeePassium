//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import KeePassiumLib

protocol ConnectionTypePickerDelegate: AnyObject {
    func shouldSelect(connectionType: RemoteConnectionType, in viewController: ConnectionTypePickerVC) -> Bool

    func didSelect(connectionType: RemoteConnectionType, in viewController: ConnectionTypePickerVC)
    func didSelectLocalStorage(in viewController: ConnectionTypePickerVC)
    func didSelectOtherLocations(in viewController: ConnectionTypePickerVC)
}

final class ConnectionTypePickerVC:
    BaseListViewController<ConnectionTypePickerVC.Section, ConnectionTypePickerVC.Item>,
    BusyStateIndicating
{

    internal typealias Snapshot = NSDiffableDataSourceSnapshot<Section, Item>
    internal typealias SectionSnapshot = NSDiffableDataSourceSectionSnapshot<Item>
    internal enum Section: ListSection {
        case localStorage
        case remoteConnections
        case otherLocations

        var header: String? {
            switch self {
            case .localStorage:
                return nil
            case .remoteConnections:
                return LString.directConnectionTitle
            case .otherLocations:
                return nil
            }
        }

        var footer: String? {
            switch self {
            case .localStorage:
                return nil
            case .remoteConnections:
                return LString.directConnectionDescription
            case .otherLocations:
                return LString.integrationViaFilesAppDescription
            }
        }
    }

    internal enum Item: Hashable {
        case service(service: RemoteConnectionType.Service, status: Status)
        case remoteConnection(RemoteConnectionType, status: Status)
        case localStorage(status: Status)
        case systemPicker(status: Status)

        struct Status: Hashable {
            var isAllowed: Bool
            var isBusy: Bool
            var needsPremium: Bool

            var isEnabled: Bool { isAllowed && !isBusy }
        }

        var status: Status {
            switch self {
            case let .service(_, status),
                 let .remoteConnection(_, status),
                 let .localStorage(status),
                 let .systemPicker(status):
                return status
            }
        }
    }

    public weak var delegate: ConnectionTypePickerDelegate?

    public var showsOtherLocations = false {
        didSet {
            _applySnapshot(animated: false)
        }
    }

    internal var _cellRegistration: UICollectionView.CellRegistration<Cell, Item>!
    internal var _expandedItems = Set<Item>()

    internal var _isBusy = false
    private lazy var titleView: SpinnerLabel = {
        let view = SpinnerLabel(frame: .zero)
        view.label.font = .preferredFont(forTextStyle: .headline)
        view.spinner.startAnimating()
        return view
    }()

    init(title: String? = nil) {
        super.init()
        titleView.label.text = title ?? LString.titleLocations
        navigationItem.titleView = titleView
        navigationItem.title = titleView.label.text
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func refresh() {
        _applySnapshot(animated: false)
    }

    public func indicateState(isBusy: Bool) {
        titleView.showSpinner(isBusy, animated: true)
        self._isBusy = isBusy
        refresh()
    }

    override func _setupDataSource() {
        _cellRegistration = _makeCellRegistration()
        super._setupDataSource()
    }

    override func _dequeueCell(
        for item: Item,
        at indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell? {
        return collectionView.dequeueConfiguredReusableCell(
            using: _cellRegistration,
            for: indexPath,
            item: item
        )
    }

    override func collectionView(
        _ collectionView: UICollectionView,
        canFocusItemAt indexPath: IndexPath
    ) -> Bool {
        return _dataSource.itemIdentifier(for: indexPath)?.status.isEnabled ?? false
    }
}

extension ConnectionTypePickerVC {
    internal func _handlePrimaryAction(for item: Item) {
        assert(item.status.isEnabled, "Disabled items must not be activatable")
        switch item {
        case .service:
            _toggleExpanded(item)
        case let .remoteConnection(connectionType, _):
            let canSelect = delegate?.shouldSelect(connectionType: connectionType, in: self) ?? false
            guard canSelect else {
                return
            }
            delegate?.didSelect(connectionType: connectionType, in: self)
        case .localStorage:
            Diag.debug("Switching to system file picker for local storage")
            delegate?.didSelectLocalStorage(in: self)
        case .systemPicker:
            Diag.debug("Switching to system file picker")
            delegate?.didSelectOtherLocations(in: self)
        }
    }
}
