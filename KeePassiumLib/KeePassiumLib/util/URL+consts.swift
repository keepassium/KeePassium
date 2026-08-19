//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import UIKit

extension URL {
    public enum Prefs {
        private static let appPermissionsURL_iOS = URL(string: UIApplication.openSettingsURLString)!

        private static let cameraPermissionPreferencesURL_macOS =
            URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera")!

        public static var cameraPermissionsURL: URL {
            if ProcessInfo.isRunningOnMac {
                return cameraPermissionPreferencesURL_macOS
            } else {
                return appPermissionsURL_iOS
            }
        }
    }

    public enum AppHelp {
        public static var helpIndex: URL { localizedURL("https://keepassium.com/apphelp/") }
        public static var changeLog: URL { localizedURL("https://keepassium.com/changelog/") }

        public static var termsAndConditions: URL { localizedURL("https://keepassium.com/terms/app") }
        public static var privacyPolicyOfflineMode: URL { localizedURL("https://keepassium.com/privacy/app") }
        public static var privacyPolicyOnlineMode: URL { localizedURL("https://keepassium.com/privacy/app") }
        public static var currentPrivacyPolicy: URL {
            if Settings.current.isNetworkAccessAllowed {
                return privacyPolicyOnlineMode
            } else {
                return privacyPolicyOfflineMode
            }
        }

        public static var quickAutoFillIntro: URL { localizedURL("https://keepassium.com/apphelp/quick-autofill/") }
        public static var autoFillMemoryLimits: URL { localizedURL("https://keepassium.com/apphelp/autofill-memory-limits/") }
        public static var autoFillSetupGuide_iOS: URL { localizedURL("https://keepassium.com/apphelp/how-to-set-up-autofill-ios/") }
        public static var autoFillSetupGuide_macOS: URL { localizedURL("https://keepassium.com/apphelp/how-to-set-up-autofill-macos/") }
        public static var autoFillSetupGuide: URL {
            if ProcessInfo.isRunningOnMac {
                return autoFillSetupGuide_macOS
            } else {
                return autoFillSetupGuide_iOS
            }
        }

        public static var perpetualFallback: URL { localizedURL("https://keepassium.com/apphelp/perpetual-fallback-license/") }
        public static var familySharing: URL { localizedURL("https://keepassium.com/apphelp/family-sharing/") }

        public static var yubikeySetup: URL { localizedURL("https://keepassium.com/apphelp/yubikey-setup/") }

        public static var usingFallbackDatabase: URL { localizedURL("https://keepassium.com/apphelp/database-unreachable-using-fallback/") }
        public static var databaseFileIsInTrashWarning: URL { localizedURL("https://keepassium.com/apphelp/database-recently-deleted-warning/") }
        public static var temporaryBackupDatabaseWarning: URL { localizedURL("https://keepassium.com/apphelp/temporary-backup-database-warning/") }

        public static let hibpMoreInfoURLString = "https://www.troyhunt.com/ive-just-launched-pwned-passwords-version-2/#cloudflareprivacyandkanonymity"

        public static var smartGroups: URL { localizedURL("https://keepassium.com/apphelp/smart-groups/") }

        public static var linkedDatabases: URL { localizedURL("https://keepassium.com/apphelp/linked-databases/") }

        public static var invalidDatabasePassword: URL { localizedURL("https://keepassium.com/apphelp/invalid-database-password/") }
        public static var fileDoesNotExist: URL { localizedURL("https://keepassium.com/apphelp/does-not-exist/") }
        public static var fileProviderUnresponsive: URL { localizedURL("https://keepassium.com/apphelp/file-provider-unresponsive/") }

        private static var websiteLanguageCode: String {
            let appLanguage = Bundle.main.preferredLocalizations.first ?? "en"
            switch appLanguage {
            case let code where code.hasPrefix("zh-Hans"):
                return "zh-CN"
            case let code where code.hasPrefix("zh-Hant"):
                return "zh-TW"
            default:
                return appLanguage
            }
        }

        private static func localizedURL(_ urlString: String) -> URL {
            var components = URLComponents(string: urlString)!
            let langItem = URLQueryItem(name: "lang", value: websiteLanguageCode)
            components.queryItems = (components.queryItems ?? []) + [langItem]
            return components.url!
        }
    }

}
