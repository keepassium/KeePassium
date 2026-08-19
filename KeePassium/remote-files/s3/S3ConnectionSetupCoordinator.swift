//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import KeePassiumLib
import UIKit

protocol S3ConnectionSetupCoordinatorDelegate: AnyObject {
    func didPickRemoteFile(
        url: URL,
        credential: NetworkCredential,
        stateIndicator: BusyStateIndicating?,
        in coordinator: S3ConnectionSetupCoordinator
    )

    func didPickRemoteFolder(
        _ folder: S3Item,
        credential: NetworkCredential,
        stateIndicator: BusyStateIndicating?,
        in coordinator: S3ConnectionSetupCoordinator
    )
}

final class S3ConnectionSetupCoordinator: BaseCoordinator, RemoteConnectionSetupAlertPresenting {
    weak var delegate: S3ConnectionSetupCoordinatorDelegate?

    private let setupMode: RemoteConnectionSetupMode
    private let setupVC: S3ConnectionSetupVC
    private var credential: NetworkCredential?

    init(mode: RemoteConnectionSetupMode, provider: S3Provider, router: NavigationRouter) {
        self.setupMode = mode
        let profile: S3ConnectionProfile
        switch mode {
        case .pick:
            profile = .makeDefault(provider: provider)
        case .edit(let oldRef),
             .reauth(let oldRef):
            if let prefixedURL = oldRef.url,
               let parsedConfig = S3ConnectionConfig(prefixedURL: prefixedURL)
            {
                let credential = CredentialManager.shared.get(for: prefixedURL)
                profile = .make(parsedConfig: parsedConfig, credential: credential)
            } else {
                profile = .makeDefault()
            }
        }
        setupVC = S3ConnectionSetupVC(profile: profile)
        super.init(router: router)
        setupVC.delegate = self
    }

    override func start() {
        super.start()
        _pushInitialViewController(setupVC, animated: true)
    }

    private func showFolder(
        folder: S3Item,
        credential: NetworkCredential,
        stateIndicator: BusyStateIndicating
    ) {
        stateIndicator.indicateState(isBusy: true)
        S3Manager.shared.getItems(
            in: folder,
            credential: credential,
            timeout: Timeout(duration: FileDataProvider.defaultTimeoutDuration),
            completionQueue: .main
        ) { [weak self, weak stateIndicator] result in
            guard let self else { return }
            stateIndicator?.indicateState(isBusy: false)
            switch result {
            case .success(let items):
                self.showFolder(items: items, parent: folder, title: folder.name)
            case .failure(let fileAccessError):
                Diag.error("Failed to get items in S3 folder [message \(fileAccessError)]")
                self._presenterForModals.showErrorAlert(fileAccessError)
            }
        }
    }

    private func showFolder(items: [S3Item], parent: S3Item?, title: String) {
        let vc = RemoteFolderViewerVC.make()
        vc.folder = parent
        vc.items = items
        vc.folderName = title
        vc.delegate = self
        switch setupMode {
        case .pick(let targetKind):
            vc.targetKind = targetKind
        case .edit:
            vc.targetKind = .file
        case .reauth:
            Diag.warning("Reauth mode tried to show folder")
            assertionFailure()
            vc.targetKind = .file
        }
        _router.push(vc, animated: true, onPop: nil)
    }

    private func checkExistenceAndPickRemoteFile(
        config: S3ConnectionConfig,
        credential: NetworkCredential,
        viewController: UIViewController & BusyStateIndicating
    ) {
        assert(config.accessMode == .direct)

        let prefixedURL = config.prefixedURL
        viewController.indicateState(isBusy: true)
        S3Manager.shared.getFileInfo(
            config: config,
            credential: credential,
            timeout: Timeout(duration: FileDataProvider.defaultTimeoutDuration),
            completionQueue: .main
        ) { [weak self, weak viewController] result in
            guard let self, let viewController else { return }
            viewController.indicateState(isBusy: false)
            switch result {
            case .success:
                Diag.info("Remote file exists, picking it")
                delegate?.didPickRemoteFile(
                    url: prefixedURL,
                    credential: credential,
                    stateIndicator: viewController,
                    in: self
                )
            case .failure(let fileAccessError):
                Diag.error("Failed to get file info [message: \(fileAccessError.localizedDescription)]")
                viewController.showErrorAlert(fileAccessError)
            }
        }
    }
}

extension S3ConnectionSetupCoordinator: RemoteFolderViewerDelegate {
    func canSaveTo(folder: RemoteFileItem?, in viewController: RemoteFolderViewerVC) -> Bool {
        folder?.supportsItemCreation ?? false
    }

    func didSelectItem(_ item: RemoteFileItem, in viewController: RemoteFolderViewerVC) {
        guard let credential else {
            Diag.warning("S3 credential missing, cancelling")
            assertionFailure()
            return
        }
        guard let s3Item = item as? S3Item else {
            Diag.warning("Unexpected type of selected item, cancelling")
            assertionFailure()
            return
        }
        if s3Item.isFolder {
            showFolder(folder: s3Item, credential: credential, stateIndicator: viewController)
            return
        }
        Diag.info("Remote file selected successfully")
        delegate?.didPickRemoteFile(
            url: s3Item.toPrefixedURL(),
            credential: credential,
            stateIndicator: viewController,
            in: self
        )
    }

    func didPressSave(to folder: RemoteFileItem, in viewController: RemoteFolderViewerVC) {
        guard let s3Folder = folder as? S3Item,
              let credential
        else {
            assertionFailure()
            return
        }
        delegate?.didPickRemoteFolder(
            s3Folder,
            credential: credential,
            stateIndicator: viewController,
            in: self
        )
    }
}

extension S3ConnectionSetupCoordinator: S3ConnectionSetupVC.Delegate {
    func didPressDone(
        profile: S3ConnectionProfile,
        credential: NetworkCredential,
        in viewController: S3ConnectionSetupVC
    ) {
        self.credential = credential
        guard let selectedConfig = profile.selectedModeConfig else {
            assertionFailure("Invalid S3 config passed validation")
            return
        }

        switch (setupMode, profile.accessMode) {
        case (.reauth, _):
            guard let reauthConfig = profile.reauthFileConfig else {
                assertionFailure("Invalid S3 reauth config passed validation")
                return
            }
            checkExistenceAndPickRemoteFile(
                config: reauthConfig,
                credential: credential,
                viewController: viewController)
        case (_, .browse):
            let folder = S3Item.root(config: selectedConfig)
            showFolder(folder: folder, credential: credential, stateIndicator: viewController)
        case (.pick(.file), .direct),
             (.edit, .direct):
            checkExistenceAndPickRemoteFile(
                config: selectedConfig,
                credential: credential,
                viewController: viewController
            )
        case (.pick(.folder), .direct):
            Diag.info("Remote folder selected, existence to be checked")
            delegate?.didPickRemoteFile(
                url: selectedConfig.prefixedURL,
                credential: credential,
                stateIndicator: viewController,
                in: self
            )
        }
    }
}
