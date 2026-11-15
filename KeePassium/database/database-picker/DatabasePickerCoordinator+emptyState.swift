//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib

extension DatabasePickerCoordinator {
    enum EmptyListConfigurator {
        static func makeConfiguration(
            for coordinator: DatabasePickerCoordinator
        ) -> UIContentUnavailableConfiguration {
            var config = UIContentUnavailableConfiguration.empty()
            config.text = LString.titleNoDatabaseFiles
            config.textProperties.color = .placeholderText
            config.image = UIImage(asset: .noDatabases)
            config.imageProperties.maximumSize = CGSize(width: 64, height: 64)
            config.imageProperties.tintColor = .placeholderText

            var openButtonConfig = UIButton.Configuration.plain()
            openButtonConfig.title = LString.actionOpenDatabase
            config.button = openButtonConfig
            config.buttonProperties.role = .primary
            config.buttonProperties.primaryAction = UIAction {
                [weak coordinator] action in
                guard let coordinator else { return }
                coordinator.startUnifiedDatabasePicker(
                    mode: .pick(.file),
                    presenter: coordinator._filePickerVC
                )
            }

            #if MAIN_APP
            var createButtonConfig = UIButton.Configuration.plain()
            createButtonConfig.title = LString.titleNewDatabase
            config.secondaryButton = createButtonConfig
            config.secondaryButtonProperties.primaryAction = UIAction {
                [weak coordinator] action in
                guard let coordinator else { return }
                coordinator.paywalledStartDatabaseCreator(presenter: coordinator._filePickerVC)
            }
            #endif

            return config
        }
    }
}
