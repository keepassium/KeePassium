//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

// swiftlint:disable line_length
extension LString {

    public static let premiumManualUpgradeTitle = NSLocalizedString(
        "[AutoFill/Premium/Upgrade/Manual/title] Premium Upgrade",
        bundle: Bundle.framework,
        value: "Premium Upgrade",
        comment: "Title of a message related to upgrading to the premium version")
    public static let premiumManualUpgradeMessage = NSLocalizedString(
        "[AutoFill/Premium/Upgrade/Manual/text] To upgrade, please manually open KeePassium from your home screen.",
        bundle: Bundle.framework,
        value: "To upgrade, please manually open KeePassium from your home screen.",
        comment: "Message shown when AutoFill cannot automatically open the main app for upgrading to a premium version.")
}

extension LString {
    public static let premiumFeatureGenericTitle = NSLocalizedString(
        "[PremiumFeature/Generic/title]",
        bundle: Bundle.framework,
        value: "Premium Feature",
        comment: "A generic title of a premium feature")
    public static let premiumFeatureGenericDescription = NSLocalizedString(
        "[PremiumFeature/Generic/description]",
        bundle: Bundle.framework,
        value: "Upgrade to Premium and enjoy KeePassium at its best.",
        comment: "A generic description of a premium feature")

    public static let premiumFeatureMultipleDatabasesTitle = NSLocalizedString(
        "[PremiumFeature/MultiDB/title] Multiple Databases",
        bundle: Bundle.framework,
        value: "Multiple Databases",
        comment: "Title of a premium feature: ability to use multiple databases (In Title Case)")
    public static let premiumFeatureMultipleDatabasesDescription = NSLocalizedString(
        "[PremiumFeature/MultiDB/description] Easily switch between databases in the premium version.",
        bundle: Bundle.framework,
        value: "Easily switch between databases in the premium version.",
        comment: "Description/advertisement for the `Multiple Databases` premium feature")

    public static let premiumFeatureHardwareKeysTitle = NSLocalizedString(
        "[PremiumFeature/HardwareKeys/title] Hardware Keys",
        bundle: Bundle.framework,
        value: "Hardware Keys",
        comment: "Title of a premium feature: ability use hardware keys (e.g. YubiKey) for encryption (In Title Case)")
    public static let premiumFeatureHardwareKeysDescription = NSLocalizedString(
        "[PremiumFeature/HardwareKeys/description]",
        bundle: Bundle.framework,
        value: "Strengthen your security with hardware keys (YubiKey) in the premium version.",
        comment: "Description/advertisement for the `Hardware Keys` premium feature")

    public static let premiumFeatureQuickAutoFillTitle = NSLocalizedString(
        "[PremiumFeature/QuickAutoFill/title]",
        bundle: Bundle.framework,
        value: "Quick AutoFill",
        comment: "Title of a premium feature: show relevant AutoFill entries right under the input field")
    public static let premiumFeatureQuickAutoFillDescription = NSLocalizedString(
        "[PremiumFeature/QuickAutoFill/description]",
        bundle: Bundle.framework,
        value: "Fill out login forms with a single tap, without even opening KeePassium.",
        comment: "Description/call to action for the `Quick AutoFill` premium feature.")

    public static let premiumFeatureBusinessCloudsTitle = NSLocalizedString(
        "[PremiumFeature/BusinessClouds/title]",
        bundle: Bundle.framework,
        value: "Corporate cloud storage",
        comment: "Title of a premium feature: access to company's cloud accounts like 'OneDrive for Business'")
    public static let premiumFeatureBusinessCloudsDescription = NSLocalizedString(
        "[PremiumFeature/BusinessClouds/description]",
        bundle: Bundle.framework,
        value: "Connect directly to enterprise storage accounts, such as OneDrive for Business.",
        comment: "Description/call to action for the `Business Cloud Storage` premium feature.")

    public static let premiumFeaturePasswordAuditTitle = NSLocalizedString(
        "[PremiumFeature/PasswordAudit/title]",
        bundle: Bundle.framework,
        value: "Password audit",
        comment: "Title of a premium feature: discover which passwords are known to be compromized")
    public static let premiumFeaturePasswordAuditDescription = NSLocalizedString(
        "[PremiumFeature/PasswordAudit/description]",
        bundle: Bundle.framework,
        value: "Find out if any of your passwords have been exposed in a known data breach.",
        comment: "Description/call to action for the `Password Audit` premium feature.")

    public static let premiumFeatureLinkedDatabasesTitle = NSLocalizedString(
        "[PremiumFeature/LinkedDatabases/title]",
        bundle: Bundle.framework,
        value: "Linked Databases",
        comment: "Title of a premium feature: ability to open databases referenced in another database (In Title Case)")
    public static let premiumFeatureLinkedDatabasesDescription = NSLocalizedString(
        "[PremiumFeature/LinkedDatabases/description]",
        bundle: Bundle.framework,
        value: "Upgrade to premium and open linked databases in one step.",
        comment: "Description/advertisement for the `Linked Databases` premium feature")

    public static let premiumFeatureCreativeAutoFillTitle = NSLocalizedString(
        "[PremiumFeature/CreativeAutoFill/title]",
        bundle: Bundle.framework,
        value: "Faster Sign-Ups",
        comment: "Title of a premium feature: easier registration of new accounts, directly in AutoFill dialog")
    public static let premiumFeatureCreativeAutoFillDescription = NSLocalizedString(
        "[PremiumFeature/CreativeAutoFill/description]",
        bundle: Bundle.framework,
        value: "Create new entries in AutoFill with main fields pre-filled.",
        comment: "Description/advertisement for the `Faster Sign-Ups` premium feature")
}
// swiftlint:enable line_length
