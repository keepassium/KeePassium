//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

protocol UnifiedFileExportCoordinatorDelegate: AnyObject {
    func didFinishExport(
        toRemoteURL remoteURL: URL,
        credential: NetworkCredential,
        in coordinator: UnifiedFileExportCoordinator
    )
    func didFinishExport(
        toLocalURL url: URL,
        in coordinator: UnifiedFileExportCoordinator
    )
}

final class UnifiedFileExportCoordinator: BaseCoordinator {
    weak var delegate: UnifiedFileExportCoordinatorDelegate?

    private let fileURL: URL
    private let data: ByteArray
    private let fileName: String
    private let connectionTypePicker: ConnectionTypePickerVC

    init(fileURL: URL, data: ByteArray, router: NavigationRouter) {
        assert(fileURL.isFileURL, "Expected a local file")
        self.fileURL = fileURL
        self.data = data
        self.fileName = fileURL.lastPathComponent
        connectionTypePicker = ConnectionTypePickerVC(title: LString.actionFileSaveAs)
        super.init(router: router)
        connectionTypePicker.delegate = self
        connectionTypePicker.showsOtherLocations = true
    }

    override func start() {
        super.start()
        _pushInitialViewController(connectionTypePicker, animated: true)
    }

    override func refresh() {
        super.refresh()
        connectionTypePicker.refresh()
    }

    private func upload<Manager: RemoteDataSourceManager>(
        _ folder: Manager.ItemType,
        oauthToken: OAuthToken,
        timeout: Timeout,
        manager: Manager,
        stateIndicator: BusyStateIndicating?,
        alertPresenter: RemoteConnectionSetupAlertPresenting
    ) {
        Diag.debug("Will upload new file")
        stateIndicator?.indicateState(isBusy: true)
        manager.getItems(in: folder, token: oauthToken, tokenUpdater: nil, timeout: timeout, completionQueue: .main) {
            [weak self, weak alertPresenter, weak stateIndicator] result in
            guard let self, let alertPresenter else { return }
            stateIndicator?.indicateState(isBusy: false)
            switch result {
            case .success(let existingItems):
                checkExistenceAndCreate(
                    fileName: self.fileName,
                    in: folder,
                    existingItems: existingItems,
                    oauthToken: oauthToken,
                    timeout: timeout,
                    manager: manager,
                    stateIndicator: stateIndicator,
                    alertPresenter: alertPresenter
                )
            case .failure(let error):
                Diag.debug("Failed to get existing items [message: \(error.localizedDescription)]")
                alertPresenter.showErrorAlert(error)
            }
        }
    }

    private func upload(
        folder: WebDAVItem,
        credential: NetworkCredential,
        timeout: Timeout,
        stateIndicator: BusyStateIndicating?,
        alertPresenter: RemoteConnectionSetupAlertPresenting
    ) {
        Diag.debug("Will upload new file to WebDAV")
        stateIndicator?.indicateState(isBusy: true)

        let webDAVManager = WebDAVManager.shared
        webDAVManager.getItems(
            in: folder,
            credential: credential,
            timeout: timeout,
            completionQueue: .main
        ) { [weak self, weak stateIndicator, weak alertPresenter] result in
            guard let self, let alertPresenter else { return }
            stateIndicator?.indicateState(isBusy: false)

            switch result {
            case .success(let existingItems):
                self.handleExistingWebDAVItemsAndUpload(
                    existingItems: existingItems,
                    in: folder,
                    credential: credential,
                    timeout: timeout,
                    webDAVManager: webDAVManager,
                    stateIndicator: stateIndicator,
                    alertPresenter: alertPresenter
                )
            case .failure(let error):
                Diag.debug("Failed to get WebDAV folder contents [message: \(error.localizedDescription)]")
                alertPresenter.showErrorAlert(error)
            }
        }
    }

    private func upload(
        folder: S3Item,
        credential: NetworkCredential,
        timeout: Timeout,
        stateIndicator: BusyStateIndicating?,
        alertPresenter: RemoteConnectionSetupAlertPresenting
    ) {
        Diag.debug("Will upload new file to S3")
        performS3Upload(
            to: folder,
            credential: credential,
            timeout: timeout,
            onlyIfAbsent: true,
            stateIndicator: stateIndicator,
            alertPresenter: alertPresenter
        )
    }

    private func performS3Upload(
        to folder: S3Item,
        credential: NetworkCredential,
        timeout: Timeout,
        onlyIfAbsent: Bool,
        stateIndicator: BusyStateIndicating?,
        alertPresenter: RemoteConnectionSetupAlertPresenting
    ) {
        stateIndicator?.indicateState(isBusy: true)
        S3Manager.shared.uploadFile(
            data: data,
            to: folder,
            fileName: fileName,
            credential: credential,
            timeout: timeout,
            onlyIfAbsent: onlyIfAbsent,
            completionQueue: .main
        ) { [weak self, weak stateIndicator, weak alertPresenter] result in
            guard let self, let alertPresenter else { return }
            stateIndicator?.indicateState(isBusy: false)
            switch result {
            case .success(let newFileItem):
                Diag.debug("File created successfully on S3")
                self.delegate?.didFinishExport(
                    toRemoteURL: newFileItem.toPrefixedURL(),
                    credential: credential,
                    in: self
                )
            case .failure(let error):
                Diag.debug("Failed to upload to S3 [message: \(error.localizedDescription)]")
                if onlyIfAbsent, case .targetAlreadyExists = error {
                    alertPresenter.showOverwriteConfirmation(fileName: self.fileName) { [weak self] _ in
                        self?.performS3Upload(
                            to: folder,
                            credential: credential,
                            timeout: timeout,
                            onlyIfAbsent: false,
                            stateIndicator: stateIndicator,
                            alertPresenter: alertPresenter
                        )
                    }
                } else {
                    alertPresenter.showErrorAlert(error)
                }
            }
        }
    }

    private func uploadDirectS3File(
        url: URL,
        credential: NetworkCredential,
        timeout: Timeout,
        stateIndicator: BusyStateIndicating?,
        alertPresenter: RemoteConnectionSetupAlertPresenting
    ) {
        performDirectS3Upload(
            url: url,
            credential: credential,
            timeout: timeout,
            onlyIfAbsent: true,
            stateIndicator: stateIndicator,
            alertPresenter: alertPresenter
        )
    }

    private func performDirectS3Upload(
        url: URL,
        credential: NetworkCredential,
        timeout: Timeout,
        onlyIfAbsent: Bool,
        stateIndicator: BusyStateIndicating?,
        alertPresenter: RemoteConnectionSetupAlertPresenting
    ) {
        stateIndicator?.indicateState(isBusy: true)
        S3Manager.shared.uploadFile(
            data: data,
            url: url,
            credential: credential,
            timeout: timeout,
            onlyIfAbsent: onlyIfAbsent,
            completionQueue: .main
        ) { [weak self, weak stateIndicator, weak alertPresenter] result in
            guard let self, let alertPresenter else { return }
            stateIndicator?.indicateState(isBusy: false)
            switch result {
            case .success:
                Diag.debug("File created successfully on S3")
                self.delegate?.didFinishExport(toRemoteURL: url, credential: credential, in: self)
            case .failure(let error):
                if onlyIfAbsent, case .targetAlreadyExists = error {
                    let objectName = Self.s3OverwriteDisplayName(for: url, fallback: self.fileName)
                    alertPresenter.showOverwriteConfirmation(fileName: objectName) { [weak self] _ in
                        self?.performDirectS3Upload(
                            url: url,
                            credential: credential,
                            timeout: timeout,
                            onlyIfAbsent: false,
                            stateIndicator: stateIndicator,
                            alertPresenter: alertPresenter
                        )
                    }
                } else {
                    alertPresenter.showErrorAlert(error)
                }
            }
        }
    }

    static func s3OverwriteDisplayName(for url: URL, fallback: String) -> String {
        guard let key = url.s3ConnectionConfig?.key, key.isNotEmpty else { return fallback }
        let objectName = key.split(separator: "/", omittingEmptySubsequences: false).last.map(String.init)
        if let objectName, !objectName.isEmpty {
            return objectName
        }
        return key
    }

    private func handleExistingWebDAVItemsAndUpload(
        existingItems: [WebDAVItem],
        in folder: WebDAVItem,
        credential: NetworkCredential,
        timeout: Timeout,
        webDAVManager: WebDAVManager,
        stateIndicator: BusyStateIndicating?,
        alertPresenter: RemoteConnectionSetupAlertPresenting
    ) {
        let fileAlreadyExists = existingItems.contains { !$0.isFolder && $0.name == self.fileName }
        if !fileAlreadyExists {
            performWebDAVUpload(
                to: folder,
                credential: credential,
                timeout: timeout,
                webDAVManager: webDAVManager,
                stateIndicator: stateIndicator,
                alertPresenter: alertPresenter
            )
            return
        }

        alertPresenter.showOverwriteConfirmation(fileName: fileName, onConfirm: {
            [weak self, weak stateIndicator, weak alertPresenter] _ in
            guard let self, let alertPresenter else { return }
            performWebDAVUpload(
                to: folder,
                credential: credential,
                timeout: timeout,
                webDAVManager: webDAVManager,
                stateIndicator: stateIndicator,
                alertPresenter: alertPresenter
            )
        })
    }

    private func performWebDAVUpload(
        to folder: WebDAVItem,
        credential: NetworkCredential,
        timeout: Timeout,
        webDAVManager: WebDAVManager,
        stateIndicator: BusyStateIndicating?,
        alertPresenter: RemoteConnectionSetupAlertPresenting
    ) {
        stateIndicator?.indicateState(isBusy: true)
        let url = folder.url.appendingPathComponent(self.fileName)

        webDAVManager.uploadFile(
            data: self.data,
            url: url,
            credential: credential,
            timeout: timeout,
            completionQueue: .main
        ) { [weak self, weak stateIndicator, weak alertPresenter] result in
            guard let self, let alertPresenter else { return }
            stateIndicator?.indicateState(isBusy: false)
            switch result {
            case .success:
                Diag.debug("File created successfully on WebDAV")
                self.delegate?.didFinishExport(
                    toRemoteURL: WebDAVFileURL.build(nakedURL: url),
                    credential: credential,
                    in: self
                )
            case .failure(let error):
                Diag.debug("Failed to get WebDAV folder contents [message: \(error.localizedDescription)]")
                alertPresenter.showErrorAlert(error)
            }
        }
    }

    private func checkExistenceAndCreate<ItemType: RemoteFileItem>(
        fileName: String,
        in folder: ItemType,
        existingItems: [ItemType],
        oauthToken: OAuthToken,
        timeout: Timeout,
        manager: some RemoteDataSourceManager<ItemType>,
        stateIndicator: BusyStateIndicating?,
        alertPresenter: RemoteConnectionSetupAlertPresenting
    ) {
        let doCreateFile = { [weak self, weak stateIndicator, weak alertPresenter] in
            guard let self else { return }
            stateIndicator?.indicateState(isBusy: true)
            manager.createFile(
                in: folder,
                contents: self.data,
                fileName: fileName,
                token: oauthToken,
                tokenUpdater: nil,
                timeout: timeout,
                completion: { [weak self, weak stateIndicator] result in
                    guard let self else { return }
                    stateIndicator?.indicateState(isBusy: false)
                    switch result {
                    case .success(let newFileItem):
                        Diag.debug("File created successfully")
                        let itemURL = newFileItem.toURL()
                        let credential = NetworkCredential(oauthToken: oauthToken)
                        self.delegate?.didFinishExport(toRemoteURL: itemURL, credential: credential, in: self)
                    case .failure(let error):
                        Diag.debug("File creation failed [message: \(error.localizedDescription)]")
                        alertPresenter?.showErrorAlert(error)
                    }
                }
            )
        }

        let fileAlreadyExists = existingItems.contains(where: {
            !$0.isFolder && $0.name == self.fileName
        })
        if !fileAlreadyExists {
            doCreateFile()
            return
        }

        alertPresenter.showOverwriteConfirmation(fileName: fileName, onConfirm: { _ in
            doCreateFile()
        })
    }
}

extension UnifiedFileExportCoordinator: ConnectionTypePickerDelegate {
    func shouldSelect(
        connectionType: RemoteConnectionType,
        in viewController: ConnectionTypePickerVC
    ) -> Bool {
        if connectionType.isPremiumUpgradeRequired {
            offerPremiumUpgrade(for: .canUseBusinessClouds, in: viewController)
            return false
        }
        return true
    }

    func didSelect(
        connectionType: KeePassiumLib.RemoteConnectionType,
        in viewController: ConnectionTypePickerVC
    ) {
        guard connectionType.fileProvider.isAllowed else {
            Diag.debug("Connection type is blocked by org settings, ignoring")
            assertionFailure()
            return
        }
        viewController.ensuringNetworkAccessPermitted { [weak self] in
            guard let self else { return }
            switch connectionType {
            case .s3Compatible:
                startS3Setup(provider: S3Provider(from: connectionType), stateIndicator: viewController)
            case .genericWebDAV,
                 .genericHTTP,
                 .hetzner,
                 .hiDriveIonos,
                 .hiDriveStrato,
                 .koofr,
                 .magentaCloud,
                 .nextcloud,
                 .owncloud,
                 .qnap,
                 .synology,
                 .woelkli:
                startWebDAVSetup(connectionType: connectionType, stateIndicator: viewController)
            case .oneDrivePersonal(let scope), .oneDriveForBusiness(let scope):
                startOneDriveSetup(scope: scope, stateIndicator: viewController)
            case .dropboxPersonal(let scope), .dropboxBusiness(let scope):
                startDropboxSetup(scope: scope, stateIndicator: viewController)
            case .googleDrive(let scope), .googleWorkspace(let scope):
                startGoogleDriveSetup(scope: scope, stateIndicator: viewController)
            }
        }
    }

    func didSelectLocalStorage(in viewController: ConnectionTypePickerVC) {
        guard FileProvider.localStorage.isAllowed else {
            Diag.debug("Local storage is blocked by org settings, ignoring")
            assertionFailure()
            return
        }
        showSystemFileExporter(directoryURL: FileKeeper.shared.docDirURL, in: viewController)
    }

    func didSelectOtherLocations(in viewController: ConnectionTypePickerVC) {
        guard ManagedAppConfig.shared.areSystemFileProvidersAllowed else {
            Diag.debug("Other locations are blocked by org settings, ignoring")
            assertionFailure()
            return
        }
        showSystemFileExporter(directoryURL: nil, in: viewController)
    }
}

extension UnifiedFileExportCoordinator: UIDocumentPickerDelegate {
    private func showSystemFileExporter(directoryURL: URL?, in viewController: UIViewController) {
        let picker = UIDocumentPickerViewController(forExporting: [fileURL], asCopy: true)
        picker.directoryURL = directoryURL
        picker.delegate = self
        picker.modalPresentationStyle = _router.navigationController.modalPresentationStyle
        viewController.present(picker, animated: true, completion: nil)
    }

    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        Diag.debug("System file export cancelled, back to location picker")
    }

    func documentPicker(
        _ controller: UIDocumentPickerViewController,
        didPickDocumentsAt urls: [URL]
    ) {
        guard let url = urls.first else { return }
        delegate?.didFinishExport(toLocalURL: url, in: self)
    }
}

extension UnifiedFileExportCoordinator: S3ConnectionSetupCoordinatorDelegate {
    private func startS3Setup(provider: S3Provider, stateIndicator: BusyStateIndicating) {
        let setupCoordinator = S3ConnectionSetupCoordinator(
            mode: .pick(.folder),
            provider: provider,
            router: _router
        )
        setupCoordinator.delegate = self
        setupCoordinator.start()
        addChildCoordinator(setupCoordinator, onDismiss: nil)
    }

    func didPickRemoteFile(
        url: URL,
        credential: NetworkCredential,
        stateIndicator: BusyStateIndicating?,
        in coordinator: S3ConnectionSetupCoordinator
    ) {
        uploadDirectS3File(
            url: url,
            credential: credential,
            timeout: Timeout(duration: FileDataProvider.defaultTimeoutDuration),
            stateIndicator: stateIndicator,
            alertPresenter: coordinator
        )
    }

    func didPickRemoteFolder(
        _ folder: S3Item,
        credential: NetworkCredential,
        stateIndicator: BusyStateIndicating?,
        in coordinator: S3ConnectionSetupCoordinator
    ) {
        upload(
            folder: folder,
            credential: credential,
            timeout: Timeout(duration: FileDataProvider.defaultTimeoutDuration),
            stateIndicator: stateIndicator,
            alertPresenter: coordinator
        )
    }
}

extension UnifiedFileExportCoordinator: GoogleDriveConnectionSetupCoordinatorDelegate {
    private func startGoogleDriveSetup(scope: OAuthScope, stateIndicator: BusyStateIndicating) {
        let setupCoordinator = GoogleDriveConnectionSetupCoordinator(
            mode: .pick(.folder),
            scope: scope,
            stateIndicator: stateIndicator,
            router: _router,
        )
        setupCoordinator.delegate = self
        setupCoordinator.start()
        addChildCoordinator(setupCoordinator, onDismiss: nil)
    }

    func didPickRemoteFile(
        url: URL,
        oauthToken: OAuthToken,
        stateIndicator: BusyStateIndicating?,
        in coordinator: GoogleDriveConnectionSetupCoordinator
    ) {
        assertionFailure("Expected didPickRemoteFolder instead")
    }

    func didPickRemoteFolder(
        _ folder: GoogleDriveItem,
        oauthToken: OAuthToken,
        stateIndicator: BusyStateIndicating?,
        in coordinator: GoogleDriveConnectionSetupCoordinator)
    {
        upload(
            folder,
            oauthToken: oauthToken,
            timeout: Timeout(duration: FileDataProvider.defaultTimeoutDuration),
            manager: GoogleDriveManager.shared,
            stateIndicator: stateIndicator,
            alertPresenter: coordinator
        )
    }
}

extension UnifiedFileExportCoordinator: DropboxConnectionSetupCoordinatorDelegate {
    private func startDropboxSetup(scope: OAuthScope, stateIndicator: BusyStateIndicating) {
        let setupCoordinator = DropboxConnectionSetupCoordinator(
            mode: .pick(.folder),
            scope: scope,
            stateIndicator: stateIndicator,
            router: _router,
        )
        setupCoordinator.delegate = self
        setupCoordinator.start()
        addChildCoordinator(setupCoordinator, onDismiss: nil)
    }

    func didPickRemoteFile(
        url: URL,
        oauthToken: OAuthToken,
        stateIndicator: BusyStateIndicating?,
        in coordinator: DropboxConnectionSetupCoordinator
    ) {
        assertionFailure("Expected didPickRemoteFolder instead")
    }

    func didPickRemoteFolder(
        _ folder: DropboxItem,
        oauthToken: OAuthToken,
        stateIndicator: BusyStateIndicating?,
        in coordinator: DropboxConnectionSetupCoordinator)
    {
        upload(
            folder,
            oauthToken: oauthToken,
            timeout: Timeout(duration: FileDataProvider.defaultTimeoutDuration),
            manager: DropboxManager.shared,
            stateIndicator: stateIndicator,
            alertPresenter: coordinator
        )
    }
}

extension UnifiedFileExportCoordinator: OneDriveConnectionSetupCoordinatorDelegate {
    private func startOneDriveSetup(scope: OAuthScope, stateIndicator: BusyStateIndicating) {
        let setupCoordinator = OneDriveConnectionSetupCoordinator(
            mode: .pick(.folder),
            scope: scope,
            stateIndicator: stateIndicator,
            router: _router
        )
        setupCoordinator.delegate = self
        setupCoordinator.start()
        addChildCoordinator(setupCoordinator, onDismiss: nil)
    }

    func didPickRemoteFile(
        url: URL,
        oauthToken: OAuthToken,
        stateIndicator: BusyStateIndicating?,
        in coordinator: OneDriveConnectionSetupCoordinator
    ) {
        assertionFailure("Expected didPickRemoteFolder instead")
    }

    func didPickRemoteFolder(
        _ folder: OneDriveItem,
        oauthToken: OAuthToken,
        stateIndicator: BusyStateIndicating?,
        in coordinator: OneDriveConnectionSetupCoordinator
    ) {
        upload(
            folder,
            oauthToken: oauthToken,
            timeout: Timeout(duration: FileDataProvider.defaultTimeoutDuration),
            manager: OneDriveManager.shared,
            stateIndicator: stateIndicator,
            alertPresenter: coordinator
        )
    }
}

extension UnifiedFileExportCoordinator: WebDAVConnectionSetupCoordinatorDelegate {
    private func startWebDAVSetup(connectionType: RemoteConnectionType, stateIndicator: BusyStateIndicating) {
        let setupCoordinator = WebDAVConnectionSetupCoordinator(
            mode: .pick(.folder),
            connectionType: connectionType,
            router: _router
        )
        setupCoordinator.delegate = self
        setupCoordinator.start()
        addChildCoordinator(setupCoordinator, onDismiss: nil)
    }

    func didPickRemoteFile(
        url: URL,
        credential: NetworkCredential,
        in coordinator: WebDAVConnectionSetupCoordinator
    ) {
        assertionFailure("Expected didPickRemoteFolder instead")
    }

    func didPickRemoteFolder(
        _ folder: WebDAVItem,
        credential: NetworkCredential,
        stateIndicator: BusyStateIndicating?,
        in coordinator: WebDAVConnectionSetupCoordinator
    ) {
        upload(
            folder: folder,
            credential: credential,
            timeout: Timeout(duration: FileDataProvider.defaultTimeoutDuration),
            stateIndicator: stateIndicator,
            alertPresenter: coordinator
        )
    }
}
