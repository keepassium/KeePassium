//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import KeePassiumLib

extension FileProvider {
    var iconSymbol: SymbolName? {
        switch self {
        case .localStorage:
            return FileProvider.getLocalStorageIconSymbol()
        case .box:
            return .fileProviderBox
        case .boxcryptor,
             .boxcryptorLegacy2020:
            return .fileProviderBoxCryptor
        case .dropbox:
            return .fileProviderDropbox
        case .googleDrive:
            return .fileProviderGoogleDrive
        case .iCloudDrive, .iCloudDriveLegacy:
            return .iCloud
        case .keepassiumWebDAV:
            return .fileProviderWebDAV
        case .keepassiumS3:
            return .fileProviderS3
        case .keepassiumOneDrivePersonal,
             .keepassiumOneDrivePersonalAppFolder,
             .keepassiumOneDriveBusiness,
             .keepassiumOneDriveBusinessAppFolder:
            return .fileProviderOneDrive
        case .keepassiumOneDriveLegacy:
            assertionFailure("Should be either Personal or Business instead")
            return .fileProviderOneDrive
        case .keepassiumDropboxPersonal,
             .keepassiumDropboxPersonalAppFolder,
             .keepassiumDropboxBusiness,
             .keepassiumDropboxBusinessAppFolder:
            return .fileProviderDropbox
        case .keepassiumDropboxLegacy:
            assertionFailure("Should be either Personal or Business instead")
            return .fileProviderDropbox
        case .keepassiumGoogleDrive,
            .keepassiumGoogleDriveAppFolder:
            return .fileProviderGoogleDrive
        case .nextcloud:
            return .fileProviderNextCloud
        case .oneDrive:
            return .fileProviderOneDrive
        case .ownCloud:
            return .fileProviderOwnCloud
        case .pCloud:
            return .fileProviderPCloud
        case .smbShare:
            return .fileProviderSMB
        case .synologyDSfile:
            return .fileProviderNAS
        case .synologyDrive:
            return .fileProviderSynologyDrive
        case .usbDrive:
            return .fileProviderUSB
        case .amerigo,
            .amerigoFree,
            .cryptomator,
            .feFileExplorer,
            .imagamIFiles,
            .megaNz,
            .magentaCloud,
            .oxDrive,
            .protonDrive,
            .qnapQFile,
            .readdleDocuments,
            .resilioSync,
            .seafilePro,
            .secureShellFish,
            .stratospherixFileBrowser,
            .syncCom,
            .tresorit,
            .yandexDisk,
            .other:
            return .fileProviderGeneric
        }
    }

    public enum LocalStorageScope {
        case forFile
        case forDrive
    }

    public static func getLocalStorageIconSymbol(scope: LocalStorageScope = .forFile) -> SymbolName {
        let device = UIDevice.current
        var intefaceIdiom = device.userInterfaceIdiom
        if ProcessInfo.isRunningOnMac {
            intefaceIdiom = .mac
        }
        switch intefaceIdiom {
        case .pad:
            if device.hasHomeButton() {
                return .iPadHomeButton
            } else {
                return .iPad
            }
        case .phone:
            if device.hasHomeButton() {
                return .iPhoneHomeButton
            } else {
                return .iPhone
            }
        case .mac:
            switch scope {
            case .forFile:
                return .fileProviderGeneric
            case .forDrive:
                return .fileProviderMacDrive
            }
        default:
            return .fileProviderGeneric
        }
    }
}
