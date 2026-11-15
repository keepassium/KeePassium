//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import AuthenticationServices
import KeePassiumLib

final class AutoFillSettingsCoordinator: BaseCoordinator {
    private let autoFillSettingsVC: AutoFillSettingsVC

    override init(router: NavigationRouter) {
        autoFillSettingsVC = AutoFillSettingsVC()
        super.init(router: router)
        autoFillSettingsVC.delegate = self
    }

    override func start() {
        super.start()
        _pushInitialViewController(autoFillSettingsVC, animated: true)
        applySettingsToVC()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(sceneDidBecomeActive),
            name: UIScene.didActivateNotification,
            object: nil)
    }

    @objc
    private func sceneDidBecomeActive(_ notification: Notification) {
        refresh()
    }

    override func refresh() {
        super.refresh()
        applySettingsToVC()
        autoFillSettingsVC.refresh()
    }

    private func applySettingsToVC() {
        #if INTUNE
        autoFillSettingsVC.setupState = .unavailable
        #else
        if QuickTypeAutoFillStorage.isEnabled {
            autoFillSettingsVC.setupState = .active
        } else {
            if autoFillSettingsVC.setupState != .activationFailed {
                autoFillSettingsVC.setupState = .needsActivation
            }
        }
        #endif
        let settings = Settings.current
        autoFillSettingsVC.isQuickAutoFillEnabled = settings.isQuickTypeEnabled
        autoFillSettingsVC.isFillPerfectResult = settings.autoFillPerfectMatch
        autoFillSettingsVC.isCopyOTPOnFill = settings.isCopyTOTPOnAutoFill
        autoFillSettingsVC.contextSavingMode = settings.autoFillContextSavingMode
        autoFillSettingsVC.isIncludeExpiredEntries = settings.isAutoFillIncludeExpiredEntries
        autoFillSettingsVC.isIncludeEntriesWithAutoFillDisabled = settings.isAutoFillIncludeEntriesWithAutoFillDisabled
        autoFillSettingsVC.isIncludeGroupsWithAutoFillDisabled = settings.isAutoFillIncludeGroupsWithAutoFillDisabled
    }
}

extension AutoFillSettingsCoordinator {
    private func refreshQuickTypeIdentities() {
        QuickTypeAutoFillStorage.removeAll()
    }

    private func openSystemAutoFillSettings() {
        ASSettingsHelper.openCredentialProviderAppSettings { [weak self] error in
            guard let self else { return }
            if let error {
                let message = (error as NSError).description
                Diag.error("Failed to open system AutoFill settings [message: \(message)]")
                HapticFeedback.play(.error)
                autoFillSettingsVC.setupState = .activationFailed
                refresh()
            }
        }
    }

    private func showAutoFillSetupGuide() {
        URLOpener(AppGroup.applicationShared).open(
            url: URL.AppHelp.autoFillSetupGuide,
            completionHandler: { success in
                if !success {
                    Diag.error("Failed to open help article")
                }
            }
        )
    }

    private func maybeSetQuickAutoFill(_ enabled: Bool, presenter: AutoFillSettingsVC) {
        if ManagedAppConfig.shared.isManaged(key: .enableQuickTypeAutoFill) {
            presenter.showManagedSettingNotification()
            setQuickAutoFill(Settings.current.isQuickTypeEnabled, presenter: presenter)
            return
        }

        if enabled {
            performPremiumActionOrOfferUpgrade(
                for: .canUseQuickTypeAutoFill,
                in: presenter,
                actionHandler: { [weak self, weak presenter] in
                    guard let self, let presenter else { return }
                    setQuickAutoFill(true, presenter: presenter)
                }
            )
        } else {
            setQuickAutoFill(false, presenter: presenter)
        }
    }

    private func setQuickAutoFill(_ enabled: Bool, presenter: AutoFillSettingsVC) {
        Settings.current.isQuickTypeEnabled = enabled
        if !Settings.current.isQuickTypeEnabled {
            QuickTypeAutoFillStorage.removeAll()
        }
        refresh()
    }

}

extension AutoFillSettingsCoordinator: AutoFillSettingsVC.Delegate {
    func didPressAutoFillSetup(
        _ state: AutoFillSettingsVC.AutoFillState,
        in viewController: AutoFillSettingsVC
    ) {
        switch state {
        case .needsActivation:
            openSystemAutoFillSettings()
        case .activationFailed, .active:
            showAutoFillSetupGuide()
        case .unavailable:
            assertionFailure("This control should be disabled")
            return
        }
        refresh()
    }

    func didPressAutoFillHelp(in viewController: AutoFillSettingsVC) {
        showAutoFillSetupGuide()
    }

    func didChangeQuickAutoFillEnabled(_ isOn: Bool, in viewController: AutoFillSettingsVC) {
        maybeSetQuickAutoFill(isOn, presenter: viewController)
        refresh()
    }

    func didChangeFillPerfectResult(_ isOn: Bool, in viewController: AutoFillSettingsVC) {
        Settings.current.autoFillPerfectMatch = isOn
        viewController.showNotificationIfManaged(setting: .autoFillPerfectMatch)
        refresh()
    }

    func didChangeCopyOTPOnFill(_ isOn: Bool, in viewController: AutoFillSettingsVC) {
        Settings.current.isCopyTOTPOnAutoFill = isOn
        viewController.showNotificationIfManaged(setting: .copyTOTPOnAutoFill)
        refresh()
    }

    func didChangeContextSavingMode(_ mode: AutoFillContextSavingMode, in viewController: AutoFillSettingsVC) {
        Settings.current.autoFillContextSavingMode = mode
        Settings.current.autoFillContextSavingModeChosenTimestamp = .now
        viewController.showNotificationIfManaged(setting: .autoFillContextSavingMode)
        refresh()
    }

    func didChangeIncludeExpiredEntries(_ isOn: Bool, in viewController: AutoFillSettingsVC) {
        Settings.current.isAutoFillIncludeExpiredEntries = isOn
        refreshQuickTypeIdentities()
        viewController.showNotificationIfManaged(setting: .autoFillIncludeExpiredEntries)
        refresh()
    }

    func didChangeIncludeEntriesWithAutoFillDisabled(_ isOn: Bool, in viewController: AutoFillSettingsVC) {
        Settings.current.isAutoFillIncludeEntriesWithAutoFillDisabled = isOn
        refreshQuickTypeIdentities()
        viewController.showNotificationIfManaged(setting: .autoFillIncludeEntriesWithAutoFillDisabled)
        refresh()
    }

    func didChangeIncludeGroupsWithAutoFillDisabled(_ isOn: Bool, in viewController: AutoFillSettingsVC) {
        Settings.current.isAutoFillIncludeGroupsWithAutoFillDisabled = isOn
        refreshQuickTypeIdentities()
        viewController.showNotificationIfManaged(setting: .autoFillIncludeGroupsWithAutoFillDisabled)
        refresh()
    }
}
