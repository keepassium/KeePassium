//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import Foundation
import KeePassiumLib

private typealias Formatter = DatabaseCleanupFormatter

protocol DatabaseCleanupCoordinatorDelegate: AnyObject {
    func didRelocateDatabase(_ databaseFile: DatabaseFile, to url: URL)
}

final class DatabaseCleanupCoordinator: BaseCoordinator {
    var databaseSaver: DatabaseSaver?
    var fileExportHelper: FileExportHelper?
    var savingProgressHost: ProgressViewHost? { return _router }
    var saveSuccessHandler: (() -> Void)?

    weak var delegate: DatabaseCleanupCoordinatorDelegate?

    private let databaseFile: DatabaseFile
    private let cleanupVC = DatabaseCleanupVC()
    private let service: DatabaseCleanupService
    private let referenceDate = Date.now
    private var options = DatabaseCleanupOptions()
    private var report: DatabaseCleanupService.Report
    private weak var reviewVC: DatabaseCleanupReviewVC?

    init(databaseFile: DatabaseFile, router: NavigationRouter) {
        self.databaseFile = databaseFile
        let database = databaseFile.database
        service = DatabaseCleanupService(database: database)
        report = service.makeReport(options: options, referenceDate: referenceDate)
        super.init(router: router)
        cleanupVC.delegate = self
        cleanupVC.database = database
        cleanupVC.options = options
        cleanupVC.compressedByteCount = databaseFile.data.count
        cleanupVC.inventory = DatabaseInventory(database: database)
        cleanupVC.report = report
    }

    override func start() {
        super.start()
        _pushInitialViewController(cleanupVC, animated: true)
        Diag.info("Starting database cleanup tool")
    }

    private func updateReport(options: DatabaseCleanupOptions) {
        self.options = options
        report = service.makeReport(options: options, referenceDate: referenceDate)
        cleanupVC.report = report
    }

    private func showPreview(for category: DatabaseCleanupService.Category) {
        let viewController: DatabaseCleanupItemsVC
        switch category {
        case .unusedCustomIcons:
            viewController = DatabaseCleanupItemsVC(
                title: category.title,
                subtitle: nil,
                content: .icons(report.unusedIcons)
            )
        case .largeCustomIcons:
            viewController = DatabaseCleanupItemsVC(
                title: category.title,
                subtitle: Formatter.overSizeLimit(byteCount: options.iconSizeThreshold),
                content: .icons(report.largeIcons)
            )
        case .largeAttachments:
            viewController = DatabaseCleanupItemsVC(
                title: category.title,
                subtitle: Formatter.overSizeLimit(byteCount: options.attachmentSizeThreshold),
                content: .attachments(report.largeAttachments)
            )
        case .expiredEntries:
            viewController = DatabaseCleanupItemsVC(
                title: category.title,
                subtitle: Formatter.expiredMoreThan(months: options.expiredAgeMonths),
                content: .entries(report.expiredEntries)
            )
        default:
            assertionFailure("Unexpected database cleanup preview")
            return
        }
        _router.push(viewController, animated: true, onPop: nil)
    }
}

extension DatabaseCleanupCoordinator: DatabaseCleanupVC.Delegate {
    func didPressDismiss(in viewController: DatabaseCleanupVC) {
        dismiss()
    }

    func didChangeOptions(_ options: DatabaseCleanupOptions, in viewController: DatabaseCleanupVC) {
        updateReport(options: options)
    }

    func didPressPreviewCategory(_ category: DatabaseCleanupService.Category, in viewController: DatabaseCleanupVC) {
        showPreview(for: category)
    }

    func didPressReview(in viewController: DatabaseCleanupVC) {
        guard report.selectedByteCount > 0 else { return }
        if Settings.current.isManaged(key: .backupDatabaseOnSave) {
            options.shouldBackupBeforeCleanup = Settings.current.isBackupDatabaseOnSave
        }
        let reviewVC = DatabaseCleanupReviewVC(report: report, options: options)
        reviewVC.delegate = self
        self.reviewVC = reviewVC
        _router.push(reviewVC, animated: true, onPop: nil)
    }
}

extension DatabaseCleanupCoordinator: DatabaseCleanupReviewVC.Delegate {
    func didToggleBackup(shouldBackup: Bool, in viewController: DatabaseCleanupReviewVC) {
        if Settings.current.isManaged(key: .backupDatabaseOnSave) {
            viewController.showManagedSettingNotification()
            options.shouldBackupBeforeCleanup = Settings.current.isBackupDatabaseOnSave
        } else {
            options.shouldBackupBeforeCleanup = shouldBackup
        }
        viewController.setShouldBackupBeforeCleanup(options.shouldBackupBeforeCleanup)
    }

    func didPressConfirm(in viewController: DatabaseCleanupReviewVC) {
        guard report.selectedByteCount > 0 else {
            assertionFailure("Review screen should be unreachable with zero selection")
            _router.pop(animated: true)
            return
        }
        Diag.info("Applying database cleanup")
        service.apply(report)
        let backup: DatabaseSaver.BackupPolicy = options.shouldBackupBeforeCleanup ? .required : .automatic
        Diag.info("Database cleanup complete, saving database [backup: \(backup)]")
        saveDatabase(databaseFile, backupPolicy: backup) { [weak self] in
            self?.dismiss()
        }
    }
}

extension DatabaseCleanupCoordinator: DatabaseSaving {
    func didRelocate(databaseFile: DatabaseFile, to newURL: URL) {
        delegate?.didRelocateDatabase(databaseFile, to: newURL)
    }

    func getDatabaseSavingErrorParent() -> UIViewController {
        return reviewVC ?? cleanupVC
    }
}
