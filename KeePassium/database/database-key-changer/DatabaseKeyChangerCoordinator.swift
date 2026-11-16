//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import KeePassiumLib

protocol DatabaseKeyChangerCoordinatorDelegate: AnyObject {
    func didChangeDatabaseKey(in coordinator: DatabaseKeyChangerCoordinator)

    func didRelocateDatabase(_ databaseFile: DatabaseFile, to url: URL)
}

final class DatabaseKeyChangerCoordinator: BaseCoordinator {
    weak var delegate: DatabaseKeyChangerCoordinatorDelegate?

    private let databaseKeyChangerVC: DatabaseKeyChangerVC

    private let databaseFile: DatabaseFile
    private let database: Database

    var databaseSaver: DatabaseSaver?
    var fileExportHelper: FileExportHelper?
    var savingProgressHost: ProgressViewHost? { nil }
    var saveSuccessHandler: (() -> Void)?

    init(databaseFile: DatabaseFile, router: NavigationRouter) {
        self.databaseFile = databaseFile
        self.database = databaseFile.database
        databaseKeyChangerVC = DatabaseKeyChangerVC(databaseFile: databaseFile)
        super.init(router: router)
        databaseKeyChangerVC.delegate = self
    }

    override func start() {
        super.start()
        _pushInitialViewController(databaseKeyChangerVC, dismissButtonStyle: .cancel, animated: true)
    }
}

extension DatabaseKeyChangerCoordinator {
    private func showKeyFilePicker() {
        let keyFilePickerCoordinator = KeyFilePickerCoordinator(router: _router)
        keyFilePickerCoordinator.delegate = self
        keyFilePickerCoordinator.start()
        addChildCoordinator(keyFilePickerCoordinator, onDismiss: nil)
    }

    private func showHardwareKeyPicker() {
        let hardwareKeyPickerCoordinator = HardwareKeyPickerCoordinator(router: _router)
        hardwareKeyPickerCoordinator.delegate = self
        hardwareKeyPickerCoordinator.setSelectedKey(databaseKeyChangerVC.hardwareKey)
        hardwareKeyPickerCoordinator.start()
        addChildCoordinator(hardwareKeyPickerCoordinator, onDismiss: nil)
    }

    private func showDiagnostics() {
        let modalRouter = NavigationRouter.createModal(style: .formSheet)
        let diagnosticsViewerCoordinator = DiagnosticsViewerCoordinator(router: modalRouter)
        diagnosticsViewerCoordinator.start()

        _router.present(modalRouter, animated: true, completion: nil)
        addChildCoordinator(diagnosticsViewerCoordinator, onDismiss: nil)
    }

    private func applyChangesAndSaveDatabase() {
        let newPassword = databaseKeyChangerVC.password
        let newKeyFile = databaseKeyChangerVC.keyFileRef
        let newHardwareKey = databaseKeyChangerVC.hardwareKey

        databaseKeyChangerVC.startProgress(animated: true)
        database.keyHelper.createCompositeKey(
            password: newPassword,
            keyFile: newKeyFile,
            challengeHandler: ChallengeResponseManager.makeHandler(
                for: newHardwareKey,
                presenter: _router.navigationController.view
            ),
            completion: { [weak self] result in
                guard let self else { return }
                switch result {
                case .success(let newCompositeKey):
                    database.changeCompositeKey(to: newCompositeKey)
                    DatabaseSettingsManager.shared.updateSettings(for: databaseFile) { dbSettings in
                        dbSettings.maybeSetMasterKey(newCompositeKey)
                        dbSettings.maybeSetAssociatedKeyFile(newKeyFile)
                        dbSettings.maybeSetAssociatedHardwareKey(newHardwareKey)
                    }
                    saveDatabase(databaseFile)
                case .failure(let errorMessage):
                    Diag.error("Failed to create new composite key [message: \(errorMessage)]")
                    databaseKeyChangerVC.stopProgress(animated: true)
                    databaseKeyChangerVC.showErrorMessage(errorMessage, haptics: .error)
                }
            }
        )
    }

}

extension DatabaseKeyChangerCoordinator: DatabaseKeyChangerVC.Delegate {
    func didPressSelectKeyFile(in viewController: DatabaseKeyChangerVC) {
        _router.dismissModals(animated: false, completion: { [weak self] in
            self?.showKeyFilePicker()
        })
    }

    func didPressSelectHardwareKey(in viewController: DatabaseKeyChangerVC) {
        _router.dismissModals(animated: false, completion: { [weak self] in
            self?.showHardwareKeyPicker()
        })
    }

    func didPressSaveChanges(in viewController: DatabaseKeyChangerVC) {
        applyChangesAndSaveDatabase()
    }
}

extension DatabaseKeyChangerCoordinator: KeyFilePickerCoordinatorDelegate {
    func didSelectKeyFile(
        _ fileRef: URLReference?,
        cause: ItemActivationCause?,
        in coordinator: KeyFilePickerCoordinator
    ) {
        assert(cause != nil, "Unexpected in single-panel mode")
        setKeyFile(fileRef)
    }

    func didEliminateKeyFile(_ keyFile: URLReference, in coordinator: KeyFilePickerCoordinator) {
        if databaseKeyChangerVC.keyFileRef == keyFile {
            setKeyFile(nil)
        }
    }

    private func setKeyFile(_ fileRef: URLReference?) {
        databaseKeyChangerVC.setKeyFile(fileRef)
        databaseKeyChangerVC.maybeFocusOnPassword()
    }
}

extension DatabaseKeyChangerCoordinator: HardwareKeyPickerCoordinatorDelegate {
    func didSelectKey(_ hardwareKey: HardwareKey?, in coordinator: HardwareKeyPickerCoordinator) {
        databaseKeyChangerVC.hideErrorMessage(animated: false)
        databaseKeyChangerVC.setHardwareKey(hardwareKey)
        databaseKeyChangerVC.maybeFocusOnPassword()
    }
}

extension DatabaseKeyChangerCoordinator: DatabaseSaving {
    func canCancelSaving(databaseFile: DatabaseFile) -> Bool {
        return false
    }

    func databaseSaver(
        _ databaseSaver: DatabaseSaver,
        didChangeProgress progress: ProgressEx,
        for databaseFile: DatabaseFile
    ) {
        guard databaseKeyChangerVC.isProgressShown else { return }
        databaseKeyChangerVC.updateProgress(with: progress)
    }

    func didCancelSaving(databaseFile: DatabaseFile) {
        Diag.info("Master key change cancelled")
        databaseKeyChangerVC.stopProgress(animated: true)
    }

    func didFailSaving(databaseFile: DatabaseFile) {
        databaseKeyChangerVC.stopProgress(animated: true)
    }

    func didSave(databaseFile: DatabaseFile) {
        Diag.info("Master key change saved")
        databaseKeyChangerVC.finishProgress(showsSuccess: true) { [self] in
            _router.pop(animated: true) { [self] in
                delegate?.didChangeDatabaseKey(in: self)
            }
        }
    }

    func didRelocate(databaseFile: DatabaseFile, to newURL: URL) {
        delegate?.didRelocateDatabase(databaseFile, to: newURL)
    }

    func getDatabaseSavingErrorParent() -> UIViewController {
        return databaseKeyChangerVC
    }

    func getDiagnosticsHandler() -> (() -> Void)? {
        return showDiagnostics
    }
}
