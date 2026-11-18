//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
// 
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import KeePassiumLib
import LocalAuthentication.LAContext

enum ImageAsset: String {
    case appCoverPattern = "app-cover-pattern"
    case backgroundPattern = "background-pattern"
    case placeholderLogo = "placeholder-splash"

    case yubikeyMFIPhoneNew = "yubikey-mfi-phone-new"
    case yubikeyMFIPhone = "yubikey-mfi-phone"
    case yubikeyMFIKey = "yubikey-mfi-key"

    case noDatabases = "no-databases"

    public func asColor() -> UIColor? {
        return UIColor(patternImage: UIImage(asset: self))
    }
}

public enum SymbolName: String, Equatable {
    public static let keyFile = Self.keyHorizontal
    public static let actionRestore = Self.clockArrowCirclepath
    public static let appPasscode = Self.entryLeverKeypad
    public static let autoFill = Self.return
    public static let databaseBackup = Self.clockArrowCirclepath
    public static let databaseCleanup = Self.arrowDownAndLineHorizontalAndArrowUp
    public static let fieldReference = Self.arrowRightCircle
    public static let largeType = Self.characterMagnify
    public static let managedParameter = Self.person2BadgeGearshape
    public static let orgLicenseProblem = Self.person2Slash
    public static let oneTimePassword = Self.clock
    public static let passkey = Self.personBadgeKey
    public static let passkeyBroken = Self.keySlash
    public static let passwordAudit = Self.networkBadgeShield
    public static let smartGroup = Self.magnifyingGlassCircle
    public static let unsavedChanges = Self.externalDriveTriangleBadgeExclamationMark

    public static var standaloneMore: Self {
        if #available(iOS 26, *) {
            Self.ellipsis
        } else {
            Self.ellipsisCircle
        }
    }

    public static let premiumBenefitMultiDB = Self.shieldBadgePlus
    public static let premiumBenefitDBTimeout = Self.clockBadgeCheckmark
    public static let premiumBenefitHardwareKeys = Self.usbDongle
    public static let premiumBenefitFieldReferences = Self.arrowshapeTurnUpForwardCircle
    public static let premiumBenefitQuickAutoFill = Self.bolt
    public static let premiumBenefitBusinessClouds = Self.briefcase
    public static let premiumBenefitPasswordAudit = Self.networkBadgeShield
    public static let premiumBenefitLinkedDatabases = Self.squareOnSquare
    public static let premiumBenefitCreativeAutoFill = Self.personBadgePlus
    public static let premiumBenefitSupport = Self.questionmarkBubble
    public static let premiumBenefitShiny = Self.faceSmiling

    case onboardingLogo = "onboarding-logo"
    case onboardingDataProtection = "onboarding-data-protection"
    case onboardingVault = "onboarding-vault"
    case onboardingPIN = "onboarding-pin"
    case onboardingFaceID = "onboarding-faceid"
    case onboardingTouchID = "onboarding-touchid"
    case onboardingOpticID = "onboarding-opticid"
    case onboardingAutoFill = "onboarding-autofill"

    case arrowDownAndLineHorizontalAndArrowUp = "arrow.down.and.line.horizontal.and.arrow.up"
    case arrowLeftAndRight = "arrow.left.and.right"
    case arrowRightCircle = "arrow.right.circle"
    case arrowTriangle2Circlepath = "arrow.triangle.2.circlepath"
    case arrowshapeTurnUpForward = "arrowshape.turn.up.forward"
    case arrowshapeTurnUpForwardCircle = "arrowshape.turn.up.forward.circle"
    case arrowUpArrowDown = "arrow.up.arrow.down"
    case asterisk = "asterisk"
    case at = "at"
    case atom = "atom"
    case autoStartStop = "autostartstop"
    case bellSlash = "bell.slash"
    case bolt = "bolt"
    case bookClosed = "book.closed"
    case briefcase = "briefcase"
    case calendarBadgeCheckmark = "calendar.badge.checkmark"
    case camera = "camera"
    case characterMagnify = "character.magnify"
    case chartLineUptrendXyaxis = "chart.line.uptrend.xyaxis"
    case checklistChecked = "checklist.checked"
    case checkmark = "checkmark"
    case checkmarkCircle = "checkmark.circle"
    case checkmarkCircleFill = "checkmark.circle.fill"
    case checkmarkSeal = "checkmark.seal"
    case checkmarkSealFill = "checkmark.seal.fill"
    case chevronDown = "chevron.down"
    case chevronForward = "chevron.forward"
    case chevronUp = "chevron.up"
    case circled1 = "1.circle"
    case circled2 = "2.circle"
    case circled3 = "3.circle"
    case circleOnSquare = "circle.on.square"
    case clock = "clock"
    case clockArrowCirclepath = "clock.arrow.circlepath"
    case clockBadgeCheckmark = "clock.badge.checkmark"
    case clockBadgeXmark = "clock.badge.xmark"
    case clockShield = "clock.shield"
    case compassDrawing = "compass.drawing"
    case dieFace3 = "die.face.3"
    case docOnDoc = "doc.on.doc"
    case docBadgePlus = "doc.badge.plus"
    case docTextMagnifyingGlass = "doc.text.magnifyingglass"
    case ellipsis = "ellipsis"
    case ellipsisCircle = "ellipsis.circle"
    case entryLeverKeypad = "entry.lever.keypad"
    case externalLink = "external-link"
    case exclamationMarkOctagonFill = "exclamationmark.octagon.fill"
    case exclamationMarkCircle = "exclamationmark.circle"
    case exclamationMarkTriangle = "exclamationmark.triangle"
    case exclamationMarkTriangleFill = "exclamationmark.triangle.fill"
    case externalDriveTriangleBadgeExclamationMark = "externaldrive.trianglebadge.exclamationmark"
    case eye = "eye"
    case eyeFill = "eye.fill"
    case faceID = "faceid"
    case faceSmiling = "face.smiling"
    case folder = "folder"
    case folderBadgePlus = "folder.badge.plus"
    case folderGridBadgePlus = "square.grid.3x1.folder.badge.plus"
    case gear = "gear"
    case gearshape = "gearshape"
    case gearshape2 = "gearshape.2"
    case globe = "globe"
    case hammer = "hammer"
    case handPointUpLeftAndText = "hand.point.up.left.and.text"
    case handThumbsUp = "hand.thumbsup"
    case heart = "heart"
    case heartTextSquare = "heart.text.square"
    case iCloud = "icloud"
    case iCloudSlash = "icloud.slash"
    case infoCircle = "info.circle"
    case internalDrive = "internaldrive"
    case iPad = "ipad"
    case iPadHomeButton = "ipad.homebutton"
    case iPhone = "iphone"
    case iPhoneHomeButton = "iphone.homebutton"
    case gift = "gift"
    case key = "key.diagonal"
    case keySlash = "key.slash"
    case keyHorizontal = "key.horizontal"

    @available(iOS 18.0, *)
    case key2OnRing = "key.2.on.ring"
    case keyboard = "keyboard"
    case lightbulb = "lightbulb"
    case listBullet = "list.bullet"
    case lock = "lock"
    case lockOpen = "lock.open"
    case lockShield = "lock.shield"
    case magnifyingGlass = "magnifyingglass"
    case magnifyingGlassCircle = "magnifyingglass.circle"
    case minus = "minus"
    case network = "network"
    case networkBadgeShield = "network.badge.shield"
    case newspaper = "newspaper"
    case nosign = "nosign"
    case noteText = "note.text"
    case paintbrush = "paintbrush"
    case paperclip = "paperclip"
    case paperclipBadgeEllipsis = "paperclip.badge.ellipsis"
    case personBadgeKey = "person.badge.key"
    case pencil = "pencil"
    case person = "person"
    case personBadgePlus = "person.badge.plus"
    case person2BadgeGearshape = "person.2.badge.gearshape"
    case person2Slash = "person.2.slash"
    case person3 = "person.3"
    case personCropCircleBadgeCheckmark = "person.crop.circle.badge.checkmark"
    case photo = "photo"
    case plus = "plus"
    case plusCircle = "plus.circle"
    case plusSquareOnSquare = "plus.square.on.square"
    case printer = "printer"
    case qrcode = "qrcode"
    case questionmarkBubble = "questionmark.bubble"
    case questionmarkCircle = "questionmark.circle"
    case questionmarkFolder = "questionmark.folder"
    case rectangleStack = "rectangle.stack"
    case rectangleCompressVertical = "rectangle.compress.vertical"
    case `return` = "return"
    case screwdriver = "screwdriver"
    case shieldBadgePlus = "shield.badge.plus"
    case shippingBox = "shippingbox"
    case sliderVertical3 = "slider.vertical.3"
    case sparkles = "sparkles"
    case starFill = "star.fill"
    case squareAndPencil = "square.and.pencil"
    case squareAndArrowDown = "square.and.arrow.down"
    case squareAndArrowUp = "square.and.arrow.up"
    case squareOnSquare = "square.on.square"
    case textformat = "textformat"
    case touchID = "touchid"
    case trash = "trash"
    case trashBadgeClock = "trash.badge.clock"
    case usbDongle = "usb.dongle"
    case wandAndStars = "wand.and.stars"
    case waveformPathEcg = "waveform.path.ecg"
    case wifiSlash = "wifi.slash"
    case wrenchAndScrewdriver = "wrench.and.screwdriver"
    case xmark = "xmark"
    case xmarkICloud = "xmark.icloud"

    case fileProviderBox = "fp.box"
    case fileProviderBoxCryptor = "fp.boxcryptor"
    case fileProviderDropbox = "fp.dropbox"
    case fileProviderGeneric = "fp.generic"
    case fileProviderGoogleDrive = "fp.googledrive"
    static let fileProviderHTTP = Self.network
    static let fileProviderMacDrive = Self.internalDrive
    case fileProviderNAS = "fp.nas"
    case fileProviderNextCloud = "fp.nextcloud"
    case fileProviderOneDrive = "fp.onedrive"
    case fileProviderOwnCloud = "fp.owncloud"
    case fileProviderPCloud = "fp.pcloud"
    case fileProviderS3 = "fp.s3"
    case fileProviderSMB = "fp.smb"
    case fileProviderSynologyDrive = "fp.synologydrive"
    case fileProviderUSB = "fp.usb"
    case fileProviderWebDAV = "fp.webdav"
}

extension UIImage {
    static var premiumBadge: UIImage? {
        UIImage.symbol(.starFill)?
            .applyingSymbolConfiguration(UIImage.SymbolConfiguration(scale: .large))?
            .withTintColor(.systemYellow, renderingMode: .alwaysOriginal)
    }
}

extension SymbolName {
    static var appProtection: SymbolName {
        LAContext.getBiometryType().symbolName ?? .appPasscode
    }
}

extension UIImage {

    public static func symbol(
        _ symbolName: SymbolName?,
        tint: UIColor? = nil,
        accessibilityLabel: String? = nil
    ) -> UIImage? {
        guard let symbolName else {
            return nil
        }

        var result = UIImage(named: symbolName.rawValue)
            ?? UIImage(systemName: symbolName.rawValue)

        if let tint {
            result = result?.withTintColor(tint, renderingMode: .alwaysOriginal)
        }
        if let accessibilityLabel {
            result?.accessibilityLabel = accessibilityLabel
        }
        return result
    }

    convenience init(asset: ImageAsset) {
        self.init(named: asset.rawValue)!
    }

    public static let kpIconMaxSize: CGFloat = 32

    static func kpIcon(forEntry entry: Entry, iconSet: DatabaseIconSet? = nil) -> UIImage? {
        if let entry2 = entry as? Entry2,
            let db2 = entry2.database as? Database2,
            let customIcon2 = db2.customIcons.first(where: { $0.uuid == entry2.customIconUUID }),
            let image = UIImage(data: customIcon2.data.asData)
        {
            return image.withGradientUnderlay()
        }
        let _iconSet = iconSet ?? Settings.current.databaseIconSet
        return _iconSet.getIcon(entry.iconID)
    }

    static func kpIcon(forGroup group: Group, iconSet: DatabaseIconSet? = nil) -> UIImage? {
        if let group2 = group as? Group2,
            let db2 = group2.database as? Database2,
            let customIcon2 = db2.customIcons.first(where: { $0.uuid == group2.customIconUUID }),
            let image = UIImage(data: customIcon2.data.asData)
        {
            return image.withGradientUnderlay()
        }
        let _iconSet = iconSet ?? Settings.current.databaseIconSet
        return _iconSet.getIcon(group.iconID)
    }

    func withGradientUnderlay() -> UIImage? {
        UIGraphicsBeginImageContextWithOptions(self.size, false, self.scale)
        guard let context = UIGraphicsGetCurrentContext() else {
            return nil
        }

        let colors = [
            CGColor(gray: 1.0, alpha: 0.2),
            CGColor(gray: 1.0, alpha: 0.05),
            CGColor(gray: 1.0, alpha: 0.0),
        ]
        guard let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceGray(),
                colors: colors as CFArray,
                locations: [0.0, 0.9, 1.0])
        else {
            return nil
        }
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let radius = max(size.width, size.height) / 2
        context.drawRadialGradient(
            gradient,
            startCenter: center,
            startRadius: 0.0,
            endCenter: center,
            endRadius: radius,
            options: CGGradientDrawingOptions.drawsBeforeStartLocation
        )

        self.draw(in: CGRect(x: 0, y: 0, width: size.width, height: size.height))
        let composed = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return composed
    }
}
