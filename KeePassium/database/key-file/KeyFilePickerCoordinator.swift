//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UniformTypeIdentifiers

protocol KeyFilePickerCoordinatorDelegate: AnyObject {
    func didSelectKeyFile(
        _ fileRef: URLReference?,
        cause: ItemActivationCause?,
        in coordinator: KeyFilePickerCoordinator
    )

    func didEliminateKeyFile(_ keyFile: URLReference, in coordinator: KeyFilePickerCoordinator)
}

class KeyFilePickerCoordinator: FilePickerCoordinator {
    enum PickerMode {
        case `import`
        case returnReference
    }

    weak var delegate: KeyFilePickerCoordinatorDelegate?

    internal var _selectedKeyFile: URLReference?
    internal var _pickerMode: PickerMode?
    internal var _fileExportHelper: FileExportHelper?
    override var _allowedDropUTIs: [UTType] { FileType.keyFileUTIs }

    init(router: NavigationRouter) {
        let itemDecorator = ItemDecorator()
        let toolbarDecorator = ToolbarDecorator()
        super.init(
            router: router,
            fileType: .keyFile,
            itemDecorator: itemDecorator,
            toolbarDecorator: toolbarDecorator,
            dismissButtonStyle: .cancel,
            appearance: .insetGrouped
        )
        title = LString.titleKeyFiles
        itemDecorator.coordinator = self
        toolbarDecorator.coordinator = self
        noSelectionItem = .init(
            title: LString.titleNoKeyFile,
            subtitle: LString.noKeyFileDescription,
            image: .symbol(.xmark))
    }

    public func selectKeyFile(_ fileRef: URLReference?, animated: Bool) {
        _selectedKeyFile = fileRef
        selectFile(fileRef, animated: animated)
    }

    override func _updateAnnouncements() {
        var announcements = [AnnouncementItem]()
        if ProcessInfo.isRunningOnMac,
           _filePickerVC.isEditing
        {
            announcements.append(.macMultiSelectHint())
        }
        self.announcements = announcements
    }

    override var _contentUnavailableConfiguration: UIContentUnavailableConfiguration? {
        return EmptyListConfigurator.makeConfiguration(for: self)
    }

    override func didSelectFile(
        _ fileRef: URLReference?,
        cause: ItemActivationCause?,
        in viewController: FilePickerVC
    ) {
        assert(cause != nil, "Unexpected for single-panel mode")
        dismiss { [self] in
            delegate?.didSelectKeyFile(fileRef, cause: cause, in: self)
        }
    }

    override func didDropFile(_ fileURL: URL, to viewController: FilePickerVC) {
        Diag.debug("Importing the dropped key file")
        _addKeyFile(url: fileURL, accessMode: .import, presenter: viewController)
    }

    override func didEliminateFile(_ fileRef: URLReference, in coordinator: FilePickerCoordinator) {
        super.didEliminateFile(fileRef, in: coordinator)
        delegate?.didEliminateKeyFile(fileRef, in: self)
    }
}
