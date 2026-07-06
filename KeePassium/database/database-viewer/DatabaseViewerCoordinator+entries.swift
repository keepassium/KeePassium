//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib

extension DatabaseViewerCoordinator {
    internal var _entryViewerCoordinator: EntryViewerCoordinator? {
        childCoordinators
            .compactMap { $0 as? EntryViewerCoordinator }
            .first
    }

    internal var _entryEditorCoordinator: EntryFieldEditorCoordinator? {
        childCoordinators
            .compactMap { $0 as? EntryFieldEditorCoordinator }
            .first
    }

    internal func _getDefaultEntryForSelection(in group: Group?) -> Entry? {
        let sortOrder = Settings.current.groupSortOrder
        guard let entries = group?.entries else { return nil }
        if let initialEntry = entries.first(where: { $0.uuid == _initialEntryUUID }) {
            return initialEntry
        }
        return entries.min { sortOrder.compare($0, $1) }
    }

    internal func _selectEntry(_ entry: Entry?) {
        _focusOnEntry(entry)
        _showEntry(entry)
    }

    internal func _focusOnEntry(_ entry: Entry?) {
        assert(_topGroupViewer != nil)
        _topGroupViewer?.selectEntry(entry, animated: false)
    }

    internal func _showEntry(_ entry: Entry?) {
        defer {
            UIMenu.rebuildMainMenu()
        }
        _currentEntry = entry
        guard let entry else {
            _splitViewController.setSecondaryRouter(nil)
            _entryViewerRouter = nil
            childCoordinators.removeAll(where: { $0 is EntryViewerCoordinator })
            return
        }
        let canEditEntry = DatabaseViewerPermissionManager
            .getPermissions(for: entry, in: _databaseFile)
            .contains(.editItem)
        let canImportOTP = canEditEntry && _database is Database2

        if let entryViewerCoordinator = self._entryViewerCoordinator {
            entryViewerCoordinator.setEntry(
                entry,
                isHistoryEntry: false,
                canEditEntry: canEditEntry
            )
            guard let _entryViewerRouter else {
                Diag.error("Coordinator without a router, aborting")
                assertionFailure()
                return
            }
            _splitViewController.setSecondaryRouter(_entryViewerRouter)

            if let _incomingOTPAuthURL, canImportOTP {
                DispatchQueue.main.async { [weak entryViewerCoordinator] in
                    entryViewerCoordinator?.setIncomingOTPAuthURL(_incomingOTPAuthURL)
                }
            }
            return
        }

        let entryViewerRouter = NavigationRouter(RouterNavigationController())
        self._entryViewerRouter = entryViewerRouter
        let entryViewerCoordinator = EntryViewerCoordinator(
            entry: entry,
            databaseFile: _databaseFile,
            isHistoryEntry: false,
            canEditEntry: canEditEntry,
            router: entryViewerRouter,
            progressHost: self
        )
        entryViewerCoordinator.delegate = self
        entryViewerCoordinator.start()
        addChildCoordinator(entryViewerCoordinator, onDismiss: { [weak self] _ in
            self?._entryViewerRouter = nil
        })

        _splitViewController.setSecondaryRouter(entryViewerRouter)

        if let _incomingOTPAuthURL, canImportOTP {
            DispatchQueue.main.async { [weak entryViewerCoordinator] in
                entryViewerCoordinator?.setIncomingOTPAuthURL(_incomingOTPAuthURL)
            }
        }
    }

    internal func _showEntryCreator() {
        _primaryRouter.dismissModals(animated: true) { [self] in
            _showEntryEditor(for: nil)
        }
    }

    internal func _showEntryEditor(
        for entryToEdit: Entry?,
        onDismiss: (() -> Void)? = nil
    ) {
        Diag.info("Will edit entry")
        guard let parent = _currentGroup else {
            Diag.warning("Parent group is not defined")
            assertionFailure()
            return
        }

        let modalRouter = NavigationRouter.createModal(style: .formSheet)
        let entryFieldEditorCoordinator = EntryFieldEditorCoordinator(
            router: modalRouter,
            databaseFile: _databaseFile,
            parent: parent,
            target: entryToEdit
        )
        entryFieldEditorCoordinator.delegate = self
        entryFieldEditorCoordinator.start()
        modalRouter.dismissAttemptDelegate = entryFieldEditorCoordinator

        _importIncomingOTPAuthURL(to: entryFieldEditorCoordinator)

        _presenterForModals.present(modalRouter, animated: true, completion: nil)
        addChildCoordinator(entryFieldEditorCoordinator, onDismiss: { [onDismiss] _ in
            onDismiss?()
        })
    }

    internal func _canPerformAutoType() -> Bool {
        guard let _currentEntry,
              _autoTypeHelper != nil
        else {
            return false
        }
        return !_currentEntry.resolvedUserName.isEmpty || !_currentEntry.resolvedPassword.isEmpty
    }

#if targetEnvironment(macCatalyst)
    internal func _performAutoType(entry: Entry) {
        guard let _autoTypeHelper else {
            assertionFailure("AutoTypeHelper not available")
            return
        }

        let username = entry.getField(EntryField.userName)?.resolvedValue ?? ""
        let password = entry.getField(EntryField.password)?.resolvedValue ?? ""
        _autoTypeHelper.tryPerformAutoType(from: _presenterForModals, username: username, password: password)
    }

    internal func _performAutoType() {
        guard let _currentEntry else {
            return
        }
        _performAutoType(entry: _currentEntry)
    }
#endif

    internal func _canCopyCurrentEntryField(_ fieldName: String) -> Bool {
        guard let _currentEntry else { return false }

        switch fieldName {
        case EntryField.totp: // special case: "virtual" field
            return _currentEntry.hasValidTOTP
        default:
            guard let value = _currentEntry.getField(fieldName)?.resolvedValue else {
                return false
            }
            return value.isNotEmpty
        }
    }

    internal func _copyCurrentEntryField(_ fieldName: String) {
        guard let _currentEntry else { return }

        switch fieldName {
        case EntryField.totp: // special case: "virtual" field
            guard let value = _currentEntry.totpGenerator()?.generate() else {
                assertionFailure("TOTP value is unexpectedly nil")
                return
            }
            Clipboard.general.copyWithTimeout(value)
        default:
            guard let value = _currentEntry.getField(fieldName)?.resolvedValue else {
                assertionFailure("Copied field is unexpectedly nil")
                return
            }
            Clipboard.general.copyWithTimeout(value)
        }
    }

    internal func _canOpenCurrentEntryURL() -> Bool {
        if let _currentEntry,
           let _ = URL.normalized(from: _currentEntry.resolvedURL, for: .opening)
        {
            return true
        }
        return false
    }

    internal func _openCurrentEntryURL() {
        guard let _currentEntry else { return }
        guard let url = URL.normalized(from: _currentEntry.resolvedURL, for: .opening) else {
            Diag.debug("Unexpected URL format, skipping")
            return
        }
        URLOpener(_topGroupViewer).open(url: url)
    }

    private func _importIncomingOTPAuthURL(to entryFieldEditorCoordinator: EntryFieldEditorCoordinator) {
        guard let incomingOTPAuthURL = _incomingOTPAuthURL else {
            return
        }

        Diag.info("Importing incoming OTP URL to entry editor")
        entryFieldEditorCoordinator.importOTPAuthURL(incomingOTPAuthURL)
    }
}

extension DatabaseViewerCoordinator {
    internal func _confirmAndDeleteEntry(_ entry: Entry, at popoverAnchor: PopoverAnchor) {
        let alert = UIAlertController.make(
            title: entry.resolvedTitle,
            message: nil,
            dismissButtonTitle: LString.actionCancel
        )
        alert.addAction(title: LString.actionDelete, style: .destructive) { [weak self, weak entry] _ in
            guard let self, let entry else { return }
            _deleteEntryConfirmed(entry)
        }
        alert.modalPresentationStyle = .popover
        popoverAnchor.apply(to: alert.popoverPresentationController)
        let presenter = _topGroupViewer ?? _presenterForModals
        presenter.present(alert, animated: true)
    }

    private func _deleteEntryConfirmed(_ entry: Entry) {
        _database.delete(entry: entry)
        entry.touch(.accessed)
        let isDeletedCurrentEntry = (entry === _currentEntry)
        if isDeletedCurrentEntry {
            _selectEntry(nil)
            _showEntry(nil)
        }
        saveDatabase(_databaseFile)
    }
}

extension DatabaseViewerCoordinator: EntryViewerCoordinatorDelegate {
    func didUpdateEntry(_ entry: Entry, in coordinator: EntryViewerCoordinator) {
        refresh()

        if _incomingOTPAuthURL != nil {
            delegate?.didCompleteOTPAuthURLImport(in: self)
        }
    }

    func didRelocateDatabase(_ databaseFile: DatabaseFile, to url: URL) {
        delegate?.didRelocateDatabase(databaseFile, to: url)
    }

    func didPressOpenLinkedDatabase(_ info: LinkedDatabaseInfo, in coordinator: EntryViewerCoordinator) {
        delegate?.didPressSwitchTo(
            databaseRef: info.databaseRef,
            compositeKey: info.compositeKey,
            in: self
        )
    }
}

extension DatabaseViewerCoordinator: EntryFieldEditorCoordinatorDelegate {
    func didUpdateEntry(_ entry: Entry, in coordinator: EntryFieldEditorCoordinator) {
        refresh()
        if _splitViewController.isCollapsed {
            let isNewEntry = coordinator.isCreating
            if isNewEntry {
                Settings.current.entryViewerPage = 0
                _selectEntry(entry)
            } else {
                _focusOnEntry(entry)
            }
        } else {
            _selectEntry(entry)
        }

        if _incomingOTPAuthURL != nil {
            delegate?.didCompleteOTPAuthURLImport(in: self)
        }

        StoreReviewSuggester.maybeShowAppReview(
            appVersion: AppInfo.version,
            occasion: .didEditItem,
            presenter: UIApplication.shared.currentActiveScene
        )
    }
}
