//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib

// swiftlint:disable line_length
extension LString {
    static let premiumScreenTitle = NSLocalizedString(
        "[Premium/PlanPicker/screenTitle]",
        value: "Premium",
        comment: "Title of the premium purchase screen. `Premium` names the paid tier of the app."
    )
    static let premiumUpgradeSubtitle = NSLocalizedString(
        "[Premium/PlanPicker/Hero/subtitle]",
        value: "Premium users keep KeePassium shiny, open source and ad-free.",
        comment: "Subtitle under the premium upgrade title. The no-break spaces keep `open source and ad-free` on one line; preserve them in translation where applicable."
    )

    static let premiumBannerRentToOwnText = NSLocalizedString(
        "[Premium/PlanPicker/Banner/RentToOwn/text]",
        value: "Subscribe for a year and get a permanent license.",
        comment: "Call to action/notice about subscriptions: after a year of subscribing, the license becomes permanent"
    )
    static let premiumBannerVersionPurchaseText = NSLocalizedString(
        "[Premium/PlanPicker/Banner/VersionPurchase/text]",
        value: "Future premium features will be a separate purchase.",
        comment: "Text of a notice about the one-time purchase"
    )
    static let premiumHowItWorks = NSLocalizedString(
        "[Premium/PlanPicker/howItWorks]",
        value: "How it works",
        comment: "Action that opens an explanation of the selected pricing plan"
    )

    static let premiumConditionNotIncluded = NSLocalizedString(
        "[Premium/PlanPicker/Condition/notIncluded]",
        value: "Not included",
        comment: "Read by the screen reader for a feature that is not part of the selected plan"
    )

    static let premiumAlreadyPurchased = NSLocalizedString(
        "[Premium/PlanPicker/alreadyPurchased]",
        value: "Already purchased?",
        comment: "Action that restores previous in-app purchases"
    )
    static let premiumTermsAndConditions = NSLocalizedString(
        "[Premium/PlanPicker/termsAndConditions]",
        value: "Terms and Conditions",
        comment: "Action that opens the Terms and Conditions web page"
    )
    static let premiumPrivacyPolicy = NSLocalizedString(
        "[Premium/PlanPicker/privacyPolicy]",
        value: "Privacy Policy",
        comment: "Action that opens the Privacy Policy web page"
    )
}

extension LString {
    static let premiumRentToOwnTitle = NSLocalizedString(
        "[Premium/RentToOwn/title]",
        value: "Rent-to-own",
        comment: "Title of the rent-to-own license info screen. A noun: rent payments accumulate into ownership."
    )
    static let premiumRTOSheetSubtitle = NSLocalizedString(
        "[Premium/RentToOwn/subtitle]",
        value: "Subscribe for a year and get a permanent license, even if you cancel.",
        comment: "Subtitle of the sheet explaining the rent-to-own subscription license"
    )
    static let premiumRTOStep1Title = NSLocalizedString(
        "[Premium/RentToOwn/Step1/title]",
        value: "Subscribe for 12+ months",
        comment: "Call to action / title of the first rent-to-own step"
    )
    static let premiumRTOStep1Text = NSLocalizedString(
        "[Premium/RentToOwn/Step1/text]",
        value: "To earn a permanent license, keep a paid subscription for at least 12 continuous months.",
        comment: "Explanation of the first rent-to-own step"
    )
    static let premiumRTOStep2Title = NSLocalizedString(
        "[Premium/RentToOwn/Step2/title]",
        value: "When you cancel",
        comment: "Title of the second rent-to-own step"
    )
    static let premiumRTOStep2Text = NSLocalizedString(
        "[Premium/RentToOwn/Step2/text]",
        value: "Qualifying premium features remain active, even without a subscription.",
        comment: "Explanation of the second rent-to-own step"
    )
    static let premiumRTOStep3Title = NSLocalizedString(
        "[Premium/RentToOwn/Step3/title]",
        value: "Keep the premium features from 12 months back",
        comment: "Title of the third rent-to-own step"
    )
    static let premiumRTOStep3Text = NSLocalizedString(
        "[Premium/RentToOwn/Step3/text]",
        value: "Only premium features added in the last 12 months of your subscription become unavailable.",
        comment: "Explanation of the third rent-to-own step"
    )
    static let premiumExampleHeader = NSLocalizedString(
        "[Premium/InfoSheet/Example/header]",
        value: "Example",
        comment: "Title of a table with an example of the license timing"
    )
    static let premiumExampleToday = NSLocalizedString(
        "[Premium/InfoSheet/Example/today]",
        value: "Today",
        comment: "First date of the example timeline: the day of the purchase or subscription start"
    )
    static let premiumRTOExampleSubscriptionStarts = NSLocalizedString(
        "[Premium/RentToOwn/Example/subscriptionStarts]",
        value: "Subscription starts",
        comment: "Event in the rent-to-own example timeline, next to its date"
    )
    static let premiumRTOExampleSubscriptionEnds = NSLocalizedString(
        "[Premium/RentToOwn/Example/subscriptionEnds]",
        value: "Subscription ends",
        comment: "Event in the rent-to-own example timeline, next to its date"
    )
    static let premiumRTOExamplePeriodValue = NSLocalizedString(
        "[Premium/RentToOwn/Example/periodValue]",
        value: "−12 months",
        comment: "Offset in the rent-to-own example timeline: counting back from the subscription end. Keep the minus sign."
    )
    static let premiumRTOExamplePeriodName = NSLocalizedString(
        "[Premium/RentToOwn/Example/periodName]",
        value: "Rent-to-own period",
        comment: "Shown next to `−12 months` in the rent-to-own example timeline"
    )
    static let premiumRTOExampleKeepText = NSLocalizedString(
        "[Premium/RentToOwn/Example/keep]",
        value: "Premium features of this date are yours to keep.",
        comment: "Conclusion of the rent-to-own example timeline, next to the computed date"
    )
    static let premiumVersionPurchaseSheetSubtitle = NSLocalizedString(
        "[Premium/VersionPurchase/subtitle]",
        value: "Like boxed software: pay once, get today’s premium features. Upgrade when you want.",
        comment: "Subtitle of the version purchase info sheet; follows the 'How it works' title"
    )
    static let premiumVersionPurchaseExampleBuyText = NSLocalizedString(
        "[Premium/VersionPurchase/Example/buy]",
        value: "You buy today’s premium features.",
        comment: "First event of the one-time purchase example timeline, next to `Today`"
    )
    static let premiumVersionPurchaseExampleLaterOn = NSLocalizedString(
        "[Premium/VersionPurchase/Example/laterOn]",
        value: "Later on",
        comment: "Indicates an unspecified future date in the one-time purchase example timeline"
    )
    static let premiumVersionPurchaseExampleLaterText = NSLocalizedString(
        "[Premium/VersionPurchase/Example/laterText]",
        value: "We add new premium features, you can skip them or upgrade at full price.",
        comment: "Event in the one-time purchase example timeline, next to `Later on`"
    )
    static let premiumVersionPurchaseExampleSupportEndsText = NSLocalizedString(
        "[Premium/VersionPurchase/Example/supportEnds]",
        value: "Email support ends. Purchased premium features still work.",
        comment: "Conclusion of the one-time purchase example timeline, next to the computed date"
    )
}

extension LString {

    static let priceTemplateMonthly = NSLocalizedString(
        "[Premium/Upgrade/price] %@ / month",
        value: "%@ / month",
        comment: "Product price for monthly premium subscription. [localizedPrice: String]"
    )
    static let priceTemplateYearly = NSLocalizedString(
        "[Premium/Upgrade/price] %@ / year",
        value: "%@ / year",
        comment: "Product price for annual premium subscription. [localizedPrice: String]"
    )
    static let premiumPriceOnceTemplate = NSLocalizedString(
        "[Premium/Upgrade/price] %@ once",
        value: "%@ once",
        comment: "Product price for once-and-forever premium. [localizedPrice: String]"
    )
    static let trialConditionsTemplate = NSLocalizedString(
        "[Premium/Trial/trial then price]",
        value: "%@ free, then %@",
        comment: "Trial conditions. For example `30 days free, then $1 per month`"
    )
    static let subscriptionConditions = NSLocalizedString(
        "[Premium/Subscription/Legal/text]",
        value: """
Payment will be charged to your Apple ID account at the confirmation of purchase.

Subscription automatically renews unless it is canceled at least 24 hours before the end of the current period. Your account will be charged for renewal within 24 hours prior to the end of the current period.

You can manage and cancel your subscriptions by going to your account settings on the App Store after purchase.
""",
        comment: "Subscription conditions"
    )

    static let planConditionUpdatesAndFixes = NSLocalizedString(
        "[Premium/Price Plan/Conditions/updates and bug fixes]",
        value: "Updates and bug fixes",
        comment: "What's included in a price plan"
    )
    static let planConditionFreemiumReminders = NSLocalizedString(
        "[Premium/Price Plan/Conditions/freemium reminders]",
        value: "Freemium reminders",
        comment: "What's included in a free plan: reminders that the version is free"
    )
    static let planConditionCommunitySupport = NSLocalizedString(
        "[Premium/Price Plan/Conditions/community support]",
        value: "Customer support: Online forums",
        comment: "What's included in a free plan: support via forums (as opposed to email support)"
    )
    static let planConditionSupportViaEmail = NSLocalizedString(
        "[Premium/Price Plan/Conditions/supportViaEmail]",
        value: "Support via email",
        comment: "What's included in a price plan: support via email"
    )
    static let planConditionOneYearEmailSupport = NSLocalizedString(
        "[Premium/Price Plan/Conditions/1 year email support]",
        value: "One year of email support",
        comment: "What's included in a price plan: 1 year of support via email"
    )
    static let premiumAllPremiumFeatures = NSLocalizedString(
        "[Premium/Price Plan/Conditions/all premium features]",
        value: "All premium features",
        comment: "What's included in a price plan"
    )
    static let planConditionCurrentPremiumFeatures = NSLocalizedString(
        "[Premium/Price Plan/Conditions/current premium features]",
        value: "Current premium features",
        comment: "What's included in a price plan: existing premium features only (as opposed to `current + future`)"
    )
    static let planConditionUpcomingPremiumFeatures = NSLocalizedString(
        "[Premium/Price Plan/Conditions/future premium features]",
        value: "Future premium features",
        comment: "What's included in a price plan: upcoming premium features (as opposed to `current only`)"
    )
    static let planConditionFamilySharing = NSLocalizedString(
        "[Premium/Price Plan/Conditions/family sharing]",
        value: "Family Sharing",
        comment: "Family Sharing programme. Translation must match Apple's: https://www.apple.com/family-sharing/"
    )

    static let premiumCallToActionUpgradeNow = NSLocalizedString(
        "[Premium/CallToAction/upgradeNow]",
        value: "Upgrade Now",
        comment: "Call to action: upgrade to premium"
    )
    static let premiumCallToActionBuyNow = NSLocalizedString(
        "[Premium/CallToAction/buyNow]",
        value: "Buy Now",
        comment: "Call to action"
    )

    static let premiumBenefitMultipleDatabasesTitle = NSLocalizedString(
        "[Premium/Benefits/MultiDB/title]",
        value: "Sync with the team",
        comment: "Title of a premium feature"
    )
    static let premiumBenefitMultipleDatabasesDescription = NSLocalizedString(
        "[Premium/Benefits/MultiDB/details]",
        value: "Add multiple databases and quickly switch between them.",
        comment: "Explanation of the premium feature"
    )
    static let premiumBenefitHardwareKeysTitle = NSLocalizedString(
        "[Premium/Benefits/HardwareKeys/title]",
        value: "Use hardware keys",
        comment: "Title of a premium feature"
    )
    static let premiumBenefitHardwareKeysDescription = NSLocalizedString(
        "[Premium/Benefits/HardwareKeys/details]",
        value: "Protect your secrets with a hardware key, such as YubiKey.",
        comment: "Explanation of the premium feature"
    )
    static let premiumBenefitQuickAutoFillTitle = premiumFeatureQuickAutoFillTitle
    static let premiumBenefitQuickAutoFillDescription = premiumFeatureQuickAutoFillDescription
    static let premiumBenefitBusinessCloudsTitle = NSLocalizedString(
        "[Premium/Benefits/BusinessClouds/title]",
        value: "Sync with corporate storage",
        comment: "Title of a premium feature"
    )
    static let premiumBenefitBusinessCloudsDescription = premiumFeatureBusinessCloudsDescription
    static let premiumBenefitPasswordAuditTitle = NSLocalizedString(
        "[Premium/Benefits/PasswordAudit/title]",
        value: "Check your passwords",
        comment: "Title of a premium feature"
    )
    static let premiumBenefitPasswordAuditDescription = premiumFeaturePasswordAuditDescription
    static let premiumBenefitLinkedDatabasesTitle = NSLocalizedString(
        "[Premium/Benefits/LinkedDatabases/title]",
        value: "Open linked databases",
        comment: "Title of a premium feature"
    )
    static let premiumBenefitLinkedDatabasesDescription = NSLocalizedString(
        "[Premium/Benefits/LinkedDatabases/details]",
        value: "Open another database in one step — using credentials stored in an entry.",
        comment: "Explanation of the premium feature"
    )
    static let premiumBenefitCreativeAutoFillTitle = NSLocalizedString(
        "[Premium/Benefits/CreativeAutoFill/title]",
        value: "Create accounts faster",
        comment: "Call to action / Title of a premium feature"
    )
    static let premiumBenefitCreativeAutoFillDescription = premiumFeatureCreativeAutoFillDescription
}
// swiftlint:enable line_length
