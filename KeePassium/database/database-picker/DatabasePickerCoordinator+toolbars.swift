//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib

extension DatabasePickerCoordinator {
    final class ToolbarDecorator: FilePickerToolbarDecorator {
        weak var coordinator: DatabasePickerCoordinator?

        func getLeftBarButtonItems(mode: FilePickerToolbarMode) -> [UIBarButtonItem]? {
            guard let coordinator else { assertionFailure(); return nil }
            switch mode {
            case .normal, .bulkEdit:
                return makeLeftBarButtonItems(coordinator: coordinator)
            }
        }

        func getRightBarButtonItems(mode: FilePickerToolbarMode) -> [UIBarButtonItem]? {
            guard let coordinator else { assertionFailure(); return nil }
            switch mode {
            case let .normal(hasSelectableFiles):
                return makeNormalRightBarButtonItems(
                    hasSelectableFiles: hasSelectableFiles,
                    coordinator: coordinator
                )
            case .bulkEdit:
                let doneBulkEditingButton = UIBarButtonItem(systemItem: .done, primaryAction: UIAction {
                    [weak coordinator] _ in
                    coordinator?._didPressDoneBulkEditing()
                })
                return [doneBulkEditingButton]
            }
        }

        func getToolbarItems(mode: FilePickerToolbarMode) -> [UIBarButtonItem]? {
            guard let coordinator else { assertionFailure(); return nil }
            switch mode {
            case .normal:
                return makeNormalToolbar(coordinator: coordinator)
            case .bulkEdit(let selectedItems):
                return makeBulkEditToolbar(for: selectedItems, coordinator: coordinator)
            }
        }
    }
}

extension DatabasePickerCoordinator.ToolbarDecorator {
    private func makeLeftBarButtonItems(coordinator: DatabasePickerCoordinator) -> [UIBarButtonItem]? {
        switch coordinator.mode {
        case .full, .light:
            return nil
        case .autoFill:
            let diagnosticAction = UIAction(title: LString.titleDiagnosticLog) { [weak coordinator] _ in
                coordinator?.didPressShowDiagnostics()
            }
            let cancelItem = UIBarButtonItem(
                systemItem: .cancel,
                primaryAction: UIAction { [weak coordinator] action in
                    coordinator?.didPressCancel()
                },
                menu: UIMenu(children: [diagnosticAction])
            )
            return [cancelItem]
        }
    }

    private func makeNormalRightBarButtonItems(
        hasSelectableFiles: Bool,
        coordinator: DatabasePickerCoordinator
    ) -> [UIBarButtonItem]? {
        let needPremium = coordinator.needsPremiumToAddDatabase()
        var menuItems = [UIMenuElement]()

        var databaseMenuItems = [UIMenuElement]()
        #if MAIN_APP
        switch coordinator.mode {
        case .full, .light:
            let createDatabaseAction = UIAction(
                title: LString.titleNewDatabase,
                image: needPremium ? .premiumBadge : .symbol(.plus),
                handler: { [weak coordinator] action in
                    let popoverAnchor = action.presentationSourceItem?.asPopoverAnchor
                    coordinator?.didPressCreateDatabase(at: popoverAnchor)
                }
            )
            databaseMenuItems.append(createDatabaseAction)
        case .autoFill:
            assertionFailure("Tried to use .autoFill mode in main app")
        }
        #endif

        let openDatabaseAction = UIAction(
            title: LString.actionOpenDatabase,
            image: needPremium ? UIImage.premiumBadge : UIImage.symbol(.folder),
            handler: { [weak coordinator] action in
                let popoverAnchor = action.presentationSourceItem?.asPopoverAnchor
                coordinator?.didPressAddDatabase(at: popoverAnchor)
            }
        )
        databaseMenuItems.append(openDatabaseAction)
        menuItems.append(UIMenu(inlineChildren: databaseMenuItems))

        let selectItemsAction = UIAction(
            title: LString.actionSelect,
            image: .symbol(.checkmarkCircle),
            attributes: hasSelectableFiles ? [] : [.disabled],
            handler: { [weak coordinator] _ in
                coordinator?._startSelecting()
            }
        )
        menuItems.append(selectItemsAction)

        let showBackupAction = UIAction(
            title: LString.titleShowBackupFiles,
            image: .symbol(.databaseBackup),
            state: Settings.current.isBackupFilesVisible ? .on : .off,
            handler: { [weak coordinator] action in
                let areShown = (action.state == .on)
                coordinator?.didToggleShowBackupFiles(shouldShow: !areShown)
            }
        )
        menuItems.append(showBackupAction)

        let currentSortOrder = Settings.current.filesSortOrder
        let sortMenuItems = UIMenu.makeFileSortMenuItems(
            current: currentSortOrder,
            handler: { [weak coordinator] newSortOrder in
                coordinator?.didChangeSortOrder(to: newSortOrder)
            }
        )
        let sortOptionsMenu = UIMenu.make(
            title: LString.titleSortOrder,
            subtitle: currentSortOrder.title,
            children: sortMenuItems
        )
        menuItems.append(sortOptionsMenu)

        let listActionsMenu = UIMenu.make(children: menuItems)
        let listActionsItem = UIBarButtonItem(
            title: LString.titleMoreActions,
            image: .symbol(.standaloneMore),
            menu: listActionsMenu)
        return [listActionsItem]
    }

    private func makeNormalToolbar(coordinator: DatabasePickerCoordinator) -> [UIBarButtonItem]? {
        switch coordinator.mode {
        case .autoFill, .light:
            return nil
        case .full:
            break
        }

        let passGenItem = UIBarButtonItem(
            title: LString.PasswordGenerator.titleRandomGenerator,
            image: .symbol(.dieFace3),
            primaryAction: UIAction { [weak coordinator] action in
                let popoverAnchor = action.presentationSourceItem?.asPopoverAnchor
                coordinator?.didPressPasswordGenerator(at: popoverAnchor)
            }
        )
        let refreshItem = UIBarButtonItem(
            systemItem: .refresh,
            primaryAction: UIAction { [weak coordinator] action in
                coordinator?.refresh()
            }
        )
        let appSettingsItem = UIBarButtonItem(
            title: LString.titleSettings,
            image: .symbol(.gearshape),
            primaryAction: UIAction { [weak coordinator] action in
                let popoverAnchor = action.presentationSourceItem?.asPopoverAnchor
                coordinator?.didPressAppSettings(at: popoverAnchor)
            }
        )

        return [
            passGenItem,
            UIBarButtonItem.flexibleSpace(),
            refreshItem,
            UIBarButtonItem.flexibleSpace(),
            appSettingsItem
        ]
    }

    private func makeBulkEditToolbar(
        for selectedFiles: [URLReference],
        coordinator: DatabasePickerCoordinator
    ) -> [UIBarButtonItem] {
        let bulkDeleteButton = UIBarButtonItem(
            systemItem: .trash,
            primaryAction: UIAction { [weak coordinator] action in
                coordinator?._confirmAndBulkDeleteFiles(
                    selectedFiles,
                    at: action.presentationSourceItem?.asPopoverAnchor
                )
            }
        )
        bulkDeleteButton.title = LString.actionDelete
        bulkDeleteButton.isEnabled = selectedFiles.count > 0
        return [UIBarButtonItem.flexibleSpace(), bulkDeleteButton]
    }
}

extension DatabasePickerCoordinator {
    private func didPressCancel() {
        dismiss()
    }

    private func didPressPasswordGenerator(at popoverAnchor: PopoverAnchor?) {
        delegate?.didPressShowRandomGenerator(at: popoverAnchor, in: _filePickerVC)
    }

    private func didPressAppSettings(at popoverAnchor: PopoverAnchor?) {
        delegate?.didPressShowAppSettings(at: popoverAnchor, in: _filePickerVC)
    }

    private func didPressShowDiagnostics() {
        delegate?.didPressShowDiagnostics(at: nil, in: _filePickerVC)
    }

    private func didToggleShowBackupFiles(shouldShow: Bool) {
        Settings.current.isBackupFilesVisible = shouldShow
        refresh()
        _filePickerVC.showNotificationIfManaged(setting: .backupFilesVisible)
    }

    private func didChangeSortOrder(to sortOrder: Settings.FilesSortOrder) {
        Settings.current.filesSortOrder = sortOrder
        refresh()
    }

    #if MAIN_APP
    private func didPressCreateDatabase(at popoverAnchor: PopoverAnchor?) {
        paywalledStartDatabaseCreator(presenter: _filePickerVC)
    }
    #endif

    private func didPressAddDatabase(at popoverAnchor: PopoverAnchor?) {
        paywalledStartUnifiedDatabasePicker(bypassPaywall: false, presenter: _filePickerVC)
    }
}
