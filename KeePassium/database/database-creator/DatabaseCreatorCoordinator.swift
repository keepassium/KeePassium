//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
// 
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import KeePassiumLib
import UIKit

protocol DatabaseCreatorCoordinatorDelegate: AnyObject {
    func didCreateDatabase(
        in databaseCreatorCoordinator: DatabaseCreatorCoordinator,
        database urlRef: URLReference)
}

class DatabaseCreatorCoordinator: BaseCoordinator {
    weak var delegate: DatabaseCreatorCoordinatorDelegate?

    private let databaseCreatorVC: DatabaseCreatorVC
    private var createdDatabaseRef: URLReference?

    var databaseSaver: DatabaseSaver?

    override init(router: NavigationRouter) {
        databaseCreatorVC = DatabaseCreatorVC()
        super.init(router: router)
        databaseCreatorVC.delegate = self
    }

    override func start() {
        super.start()
        _pushInitialViewController(databaseCreatorVC, dismissButtonStyle: .cancel, animated: true)
    }

    private func createEmptyLocalFile(fileName: String) throws -> URL {
        let fileManager = FileManager()
        let docDir = try fileManager.url(
            for: .documentDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: false
        )
        let tmpDir = try fileManager.url(
            for: .itemReplacementDirectory,
            in: .userDomainMask,
            appropriateFor: docDir,
            create: true
        )
        let tmpFileURL = tmpDir
            .appendingPathComponent(fileName, isDirectory: false)
            .appendingPathExtension(FileType.DatabaseExtensions.kdbx)

        do {
            try? fileManager.removeItem(at: tmpFileURL)
            try Data().write(to: tmpFileURL, options: [])
        } catch {
            Diag.error("Failed to create temporary file [message: \(error.localizedDescription)]")
            throw error
        }
        return tmpFileURL
    }

    private func instantiateDatabase(fileName: String) {
        let tmpFileURL: URL
        do {
            tmpFileURL = try createEmptyLocalFile(fileName: fileName)
        } catch {
            Diag.error("Failed to create temporary database [message: \(error.localizedDescription)]")
            databaseCreatorVC.showErrorMessage(error.localizedDescription, haptics: .error)
            return
        }

        let _challengeHandler = ChallengeResponseManager.makeHandler(
            for: databaseCreatorVC.hardwareKey,
            presenter: _router.navigationController.view
        )
        DatabaseManager.createDatabase(
            databaseURL: tmpFileURL,
            password: databaseCreatorVC.password,
            keyFile: databaseCreatorVC.keyFileRef,
            challengeHandler: _challengeHandler,
            template: { [weak self] rootGroup2 in
                rootGroup2.name = fileName // override default "/" with a meaningful name
                self?.addTemplateItems(to: rootGroup2)
            },
            completion: { [weak self] result in
                switch result {
                case .success(let databaseFile):
                    self?.saveDatabase(databaseFile)
                case .failure(let errorMessage):
                    Diag.error("Failed to create database [message: \(errorMessage)]")
                    self?.databaseCreatorVC.showErrorMessage(errorMessage, haptics: .error)
                }
            }
        )
    }

    private func addTemplateItems(to rootGroup: Group2) {
        let groupGeneral = rootGroup.createGroup()
        groupGeneral.iconID = .folder
        groupGeneral.name = NSLocalizedString(
            "[Database/Create/TemplateGroup/title] General",
            value: "General",
            comment: "Predefined group in a new database")

        let groupInternet = rootGroup.createGroup()
        groupInternet.iconID = .globe
        groupInternet.name = NSLocalizedString(
            "[Database/Create/TemplateGroup/title] Internet",
            value: "Internet",
            comment: "Predefined group in a new database")

        let groupEmail = rootGroup.createGroup()
        groupEmail.iconID = .envelopeOpen
        groupEmail.name = NSLocalizedString(
            "[Database/Create/TemplateGroup/title] Email",
            value: "Email",
            comment: "Predefined group in a new database")

        let groupHomebanking = rootGroup.createGroup()
        groupHomebanking.iconID = .currency
        groupHomebanking.name = NSLocalizedString(
            "[Database/Create/TemplateGroup/title] Finance",
            value: "Finance",
            comment: "Predefined group in a new database")

        let groupNetwork = rootGroup.createGroup()
        groupNetwork.iconID = .server
        groupNetwork.name = NSLocalizedString(
            "[Database/Create/TemplateGroup/title] Network",
            value: "Network",
            comment: "Predefined group in a new database")

        let groupLinux = rootGroup.createGroup()
        groupLinux.iconID = .apple
        groupLinux.name = NSLocalizedString(
            "[Database/Create/TemplateGroup/title] OS",
            value: "OS",
            comment: "Predefined `Operating system` group in a new database")

        let sampleEntry = rootGroup.createEntry()
        sampleEntry.iconID = .key
        sampleEntry.rawTitle = NSLocalizedString(
            "[Database/Create/TemplateEntry/title] Sample Entry",
            value: "Sample Entry",
            comment: "Title for a sample entry")
        sampleEntry.rawUserName = NSLocalizedString(
            "[Database/Create/TemplateEntry/userName] john.smith",
            value: "john.smith",
            comment: "User name for a sample entry. Set it to a typical person name for your language ( https://en.wikipedia.org/wiki/List_of_placeholder_names_by_language).")
        sampleEntry.rawPassword = NSLocalizedString(
            "[Database/Create/TemplateEntry/password] pa$$word",
            value: "pa$$word",
            comment: "Password for a sample entry. Translation is optional.")
        sampleEntry.rawURL = "https://keepassium.com"
        sampleEntry.rawNotes = NSLocalizedString(
            "[Database/Create/TemplateEntry/notes] You can also store some notes, if you like.",
            value: "You can also store some notes, if you like.",
            comment: "Note for a sample entry")
    }

    private func saveDatabase(_ databaseFile: DatabaseFile) {
        assert(databaseSaver == nil)
        databaseSaver = DatabaseSaver(
            databaseFile: databaseFile,
            skipTasks: [
                .backupOriginal,
                .updateLatestBackup,
                .updateQuickAutoFill,
            ],
            timeoutDuration: FileDataProvider.defaultTimeoutDuration,
            delegate: self
        )
        databaseSaver!.save()
    }

    private func pickTargetLocation(for databaseFile: DatabaseFile) {
        assert(databaseFile.fileURL.isFileURL)
        assert(databaseFile.data.count > 0)

        let exportCoordinator = UnifiedFileExportCoordinator(
            fileURL: databaseFile.fileURL,
            data: databaseFile.data,
            router: _router
        )
        exportCoordinator.delegate = self
        exportCoordinator.start()
        addChildCoordinator(exportCoordinator, onDismiss: nil)
    }

    private func addCreatedDatabase(at finalURL: URL) {
        let fileKeeper = FileKeeper.shared
        fileKeeper.addFile(url: finalURL, fileType: .database, mode: .openInPlace) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let addedRef):
                DatabaseSettingsManager.shared.removeSettings(for: addedRef, onlyIfUnused: false)
                showPasswordResetWarning(for: addedRef)
            case .failure(let fileKeeperError):
                Diag.error("Failed to add created file [mesasge: \(fileKeeperError.localizedDescription)]")
                _presenterForModals.showErrorAlert(fileKeeperError)
            }
        }
    }

    private func showPasswordResetWarning(for databaseRef: URLReference) {
        assert(createdDatabaseRef == nil, "Reminder is already shown")
        createdDatabaseRef = databaseRef
        let reminderVC = DatabaseCreatorReminderVC()
        reminderVC.delegate = self
        reminderVC.navigationItem.hidesBackButton = true
        _router.push(reminderVC, animated: true, onPop: nil)
    }

    private func showDiagnostics() {
        let diagnosticsViewerCoordinator = DiagnosticsViewerCoordinator(router: _router)
        addChildCoordinator(diagnosticsViewerCoordinator, onDismiss: nil)
        diagnosticsViewerCoordinator.start()
    }
}

extension DatabaseCreatorCoordinator: DatabaseCreatorVC.Delegate {
    func didPressSaveDatabase(in databaseCreatorVC: DatabaseCreatorVC) {
        instantiateDatabase(fileName: databaseCreatorVC.databaseFileName)
    }

    func didPressPickKeyFile(in databaseCreatorVC: DatabaseCreatorVC, at popoverAnchor: PopoverAnchor) {
        _router.dismissModals(animated: false, completion: { [weak self] in
            self?.showKeyFilePicker(at: popoverAnchor)
        })
    }

    func didPressPickHardwareKey(
        in databaseCreatorVC: DatabaseCreatorVC,
        at popoverAnchor: PopoverAnchor
    ) {
        _router.dismissModals(animated: false, completion: { [weak self] in
            self?.showHardwareKeyPicker(at: popoverAnchor)
        })
    }
}

extension DatabaseCreatorCoordinator: KeyFilePickerCoordinatorDelegate {
    private func showKeyFilePicker(at popoverAnchor: PopoverAnchor) {
        let keyFilePickerCoordinator = KeyFilePickerCoordinator(router: _router)
        keyFilePickerCoordinator.delegate = self
        keyFilePickerCoordinator.start()
        addChildCoordinator(keyFilePickerCoordinator, onDismiss: nil)
    }

    func didSelectKeyFile(
        _ fileRef: URLReference?,
        cause: ItemActivationCause?,
        in coordinator: KeyFilePickerCoordinator
    ) {
        assert(cause != nil, "File selected but not activated?")
        setKeyFile(fileRef)
    }

    func didEliminateKeyFile(_ keyFile: URLReference, in coordinator: KeyFilePickerCoordinator) {
        if databaseCreatorVC.keyFileRef == keyFile {
            setKeyFile(nil)
        }
    }

    func setKeyFile(_ fileRef: URLReference?) {
        databaseCreatorVC.setKeyFile(fileRef)
        databaseCreatorVC.maybeFocusOnPassword()
    }
}

extension DatabaseCreatorCoordinator: DatabaseSaverDelegate {
    func databaseSaver(_ databaseSaver: DatabaseSaver, willSave databaseFile: DatabaseFile) {
        databaseCreatorVC.indicateState(isBusy: true)    }

    func databaseSaver(
        _ databaseSaver: DatabaseSaver,
        didChangeProgress progress: ProgressEx,
        for databaseFile: DatabaseFile
    ) {
    }

    func databaseSaverResolveConflict(
        _ databaseSaver: DatabaseSaver,
        local: DatabaseFile,
        remoteURL: URL,
        remoteData: ByteArray,
        completion: @escaping DatabaseSaver.ConflictResolutionHandler
    ) {
        Diag.warning("Sync conflict when creating a new database. Overwriting")
        assertionFailure()
        completion(.overwrite(local.data))
    }

    func databaseSaver(
        _ databaseSaver: DatabaseSaver,
        didCancelSaving databaseFile: DatabaseFile
    ) {
        self.databaseSaver = nil
        databaseCreatorVC.indicateState(isBusy: false)
    }

    func databaseSaver(_ databaseSaver: DatabaseSaver, didSave databaseFile: DatabaseFile) {
        self.databaseSaver = nil

        pickTargetLocation(for: databaseFile)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak databaseCreatorVC] in
            databaseCreatorVC?.indicateState(isBusy: false)
        }
    }

    func databaseSaver(
        _ databaseSaver: DatabaseSaver,
        didFailSaving databaseFile: DatabaseFile,
        with error: Error
    ) {
        self.databaseSaver = nil
        databaseCreatorVC.indicateState(isBusy: false)

        guard let localizedError = error as? LocalizedError else {
            databaseCreatorVC.showErrorMessage(error.localizedDescription, haptics: .error)
            return
        }

        let errorMessageParts = [
            localizedError.localizedDescription,
            localizedError.failureReason,
            localizedError.recoverySuggestion
        ]
        let errorMessage = errorMessageParts.compactMap { $0 }.joined(separator: "\n")
        databaseCreatorVC.showErrorMessage(errorMessage, haptics: .error)
    }
}

extension DatabaseCreatorCoordinator: UnifiedFileExportCoordinatorDelegate {
    func didFinishExport(
        toRemoteURL remoteURL: URL,
        credential: NetworkCredential,
        in coordinator: UnifiedFileExportCoordinator
    ) {
        databaseCreatorVC.indicateState(isBusy: false)
        CredentialManager.shared.store(credential: credential, for: remoteURL)
        self.addCreatedDatabase(at: remoteURL)
    }

    func didFinishExport(
        toLocalURL url: URL,
        in coordinator: UnifiedFileExportCoordinator
    ) {
        databaseCreatorVC.indicateState(isBusy: false)
        self.addCreatedDatabase(at: url)
    }
}

extension DatabaseCreatorCoordinator: DatabaseCreatorReminderVC.Delegate {
    func didPressContinue(in viewController: DatabaseCreatorReminderVC) {
        guard let createdDatabaseRef else {
            assertionFailure("Created database is not set")
            return
        }
        dismiss()
        delegate?.didCreateDatabase(in: self, database: createdDatabaseRef)
    }
}

extension DatabaseCreatorCoordinator: HardwareKeyPickerCoordinatorDelegate {
    func showHardwareKeyPicker(at popoverAnchor: PopoverAnchor) {
        let hardwareKeyPickerCoordinator = HardwareKeyPickerCoordinator(router: _router)
        hardwareKeyPickerCoordinator.delegate = self
        hardwareKeyPickerCoordinator.setSelectedKey(databaseCreatorVC.hardwareKey)
        hardwareKeyPickerCoordinator.start()

        addChildCoordinator(hardwareKeyPickerCoordinator, onDismiss: nil)
    }

    func didSelectKey(_ hardwareKey: HardwareKey?, in coordinator: HardwareKeyPickerCoordinator) {
        databaseCreatorVC.hideErrorMessage(animated: false)
        databaseCreatorVC.setHardwareKey(hardwareKey)
        databaseCreatorVC.maybeFocusOnPassword()
    }
}
