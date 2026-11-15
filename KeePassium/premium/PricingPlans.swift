//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import KeePassiumLib
import StoreKit

struct PricingPlanCondition {
    enum Kind {
        case updatesAndFixes
        case freemiumReminders
        case communitySupport
        case emailSupport
        case oneYearEmailSupport
        case allPremiumFeatures
        case upcomingPremiumFeatures
        case currentPremiumFeatures
        case familySharing
    }

    var kind: Kind
    var isIncluded: Bool
    var infoURL: URL?

    init(kind: Kind, isIncluded: Bool, infoURL: URL? = nil) {
        self.kind = kind
        self.isIncluded = isIncluded
        self.infoURL = infoURL
    }

    var localizedTitle: String {
        switch kind {
        case .updatesAndFixes:
            return LString.planConditionUpdatesAndFixes
        case .freemiumReminders:
            return LString.planConditionFreemiumReminders
        case .communitySupport:
            return LString.planConditionCommunitySupport
        case .emailSupport:
            return LString.planConditionSupportViaEmail
        case .oneYearEmailSupport:
            return LString.planConditionOneYearEmailSupport
        case .allPremiumFeatures:
            return LString.premiumAllPremiumFeatures
        case .upcomingPremiumFeatures:
            return LString.planConditionUpcomingPremiumFeatures
        case .currentPremiumFeatures:
            return LString.planConditionCurrentPremiumFeatures
        case .familySharing:
            return LString.planConditionFamilySharing
        }
    }
}

struct PricingPlanBenefit {
    var symbolName: SymbolName
    var title: String
    var description: String?

    static let multipleDatabases = PricingPlanBenefit(
        symbolName: .premiumBenefitMultiDB,
        title: LString.premiumBenefitMultipleDatabasesTitle,
        description: LString.premiumBenefitMultipleDatabasesDescription
    )
    static let hardwareKeyChallengeResponse = PricingPlanBenefit(
        symbolName: .premiumBenefitHardwareKeys,
        title: LString.premiumBenefitHardwareKeysTitle,
        description: LString.premiumBenefitHardwareKeysDescription
    )
    static let businessClouds = PricingPlanBenefit(
        symbolName: .premiumBenefitBusinessClouds,
        title: LString.premiumBenefitBusinessCloudsTitle,
        description: LString.premiumBenefitBusinessCloudsDescription
    )
    static let passwordAudit = PricingPlanBenefit(
        symbolName: .premiumBenefitPasswordAudit,
        title: LString.premiumBenefitPasswordAuditTitle,
        description: LString.premiumBenefitPasswordAuditDescription
    )
    static let quickAutoFill = PricingPlanBenefit(
        symbolName: .premiumBenefitQuickAutoFill,
        title: LString.premiumBenefitQuickAutoFillTitle,
        description: LString.premiumBenefitQuickAutoFillDescription
    )
    static let linkedDatabases = PricingPlanBenefit(
        symbolName: .premiumBenefitLinkedDatabases,
        title: LString.premiumBenefitLinkedDatabasesTitle,
        description: LString.premiumBenefitLinkedDatabasesDescription
    )
    static let creativeAutoFill = PricingPlanBenefit(
        symbolName: .premiumBenefitCreativeAutoFill,
        title: LString.premiumBenefitCreativeAutoFillTitle,
        description: LString.premiumBenefitCreativeAutoFillDescription
    )

    static let all: [PricingPlanBenefit] = [
        .multipleDatabases,
        .hardwareKeyChallengeResponse,
        .businessClouds,
        .creativeAutoFill,
        .quickAutoFill,
        .passwordAudit,
        .linkedDatabases,
    ]
}

class PricingPlanFactory {
    static func make(for product: Product) -> PricingPlan? {
        guard let iapProduct = InAppProduct(rawValue: product.id) else {
            assertionFailure()
            Diag.error("IAP with unrecognized product ID [id: \(product.id)]")
            return nil
        }
        assert(iapProduct.kind == .premium, "Wrong IAP product kind encountered")

        switch iapProduct {
        case .betaForever:
            return nil
        case .forever,
             .forever2:
            return PricingPlanPremiumForever(product)
        case .montlySubscription:
            return PricingPlanPremiumMonthly(product)
        case .yearlySubscription:
            return PricingPlanPremiumYearly(product)
        case .version88,
             .version96,
             .version99,
             .version120,
             .version139,
             .version154,
             .version166:
            return PricingPlanVersionPurchase(product)
        case .donationSmall,
             .donationMedium,
             .donationLarge:
            assertionFailure()
            return nil
        }
    }
}

class PricingPlan {
    enum Kind {
        case subscription
        case versionPurchase
        case forever
    }

    fileprivate(set) var product: Product?
    fileprivate(set) var planKind: Kind?
    fileprivate(set) var title: String
    fileprivate(set) var isFree: Bool

    fileprivate(set) var isDefault: Bool
    fileprivate(set) var price: Decimal
    fileprivate(set) var localizedPrice: String
    fileprivate(set) var localizedPriceWithPeriod: String?

    fileprivate(set) var callToAction: String
    fileprivate(set) var ctaSubtitle: String?

    fileprivate(set) var conditions: [PricingPlanCondition]
    fileprivate(set) var smallPrint: String?

    init(_ product: Product? = nil) {
        self.product = product
        self.planKind = Self.inferPlanKind(from: product)
        self.title = product?.displayName ?? ""
        self.isFree = product.map { $0.price == 0 } ?? true
        self.isDefault = false
        self.price = product?.price ?? 0
        self.localizedPrice = product?.displayPrice ?? ""
        self.localizedPriceWithPeriod = nil
        self.callToAction = LString.premiumCallToActionUpgradeNow
        self.ctaSubtitle = nil
        self.conditions = []
        self.smallPrint = nil
    }

    private static func inferPlanKind(from product: Product?) -> Kind? {
        guard let product,
              let iapProduct = InAppProduct(rawValue: product.id),
              iapProduct.kind == .premium
        else {
            return nil
        }
        if iapProduct.isSubscription {
            return .subscription
        }
        if iapProduct.isVersionPurchase {
            return .versionPurchase
        }
        return .forever
    }

    fileprivate func maybeOfferTrial() {
        guard let product,
              PremiumManager.shared.isTrialAvailable
        else {
            return
        }
        guard let localizedTrialDuration = product.localizedTrialDuration else {
            return
        }
        guard let localizedPriceWithPeriod else {
            assertionFailure("Need a subscription price")
            return
        }
        ctaSubtitle = String.localizedStringWithFormat(
            LString.trialConditionsTemplate, // "%@ free, then %@",
            localizedTrialDuration,
            localizedPriceWithPeriod
        )
    }
}

class PricingPlanPremiumMonthly: PricingPlan {
    init(_ product: Product) {
        super.init(product)
        self.localizedPriceWithPeriod =
            String.localizedStringWithFormat(LString.priceTemplateMonthly, localizedPrice)
        self.callToAction = LString.premiumCallToActionUpgradeNow
        self.ctaSubtitle = nil
        self.conditions = [
            PricingPlanCondition(kind: .allPremiumFeatures, isIncluded: true),
            PricingPlanCondition(kind: .updatesAndFixes, isIncluded: true),
            PricingPlanCondition(kind: .emailSupport, isIncluded: true),
            PricingPlanCondition(kind: .familySharing, isIncluded: true, infoURL: URL.AppHelp.familySharing),
        ]
        self.smallPrint = LString.subscriptionConditions
        self.maybeOfferTrial()
    }
}

class PricingPlanPremiumYearly: PricingPlan {
    init(_ product: Product) {
        super.init(product)

        isDefault = true
        self.planKind = .subscription
        self.localizedPriceWithPeriod =
            String.localizedStringWithFormat(LString.priceTemplateYearly, localizedPrice)
        self.callToAction = LString.premiumCallToActionUpgradeNow
        self.ctaSubtitle = nil
        self.conditions = [
            PricingPlanCondition(kind: .allPremiumFeatures, isIncluded: true),
            PricingPlanCondition(kind: .updatesAndFixes, isIncluded: true),
            PricingPlanCondition(kind: .emailSupport, isIncluded: true),
            PricingPlanCondition(kind: .familySharing, isIncluded: true, infoURL: URL.AppHelp.familySharing),
        ]
        self.smallPrint = LString.subscriptionConditions
        self.maybeOfferTrial()
    }
}

class PricingPlanVersionPurchase: PricingPlan {
    init(_ product: Product) {
        super.init(product)
        self.localizedPriceWithPeriod = localizedPrice
        self.callToAction = LString.premiumCallToActionBuyNow
        self.ctaSubtitle = nil
        self.conditions = [
            PricingPlanCondition(kind: .currentPremiumFeatures, isIncluded: true),
            PricingPlanCondition(kind: .updatesAndFixes, isIncluded: true),
            PricingPlanCondition(kind: .oneYearEmailSupport, isIncluded: true),
            PricingPlanCondition(kind: .upcomingPremiumFeatures, isIncluded: false),
            PricingPlanCondition(kind: .familySharing, isIncluded: false, infoURL: URL.AppHelp.familySharing),
        ]
        self.smallPrint = nil
    }
}

class PricingPlanPremiumForever: PricingPlan {
    init(_ product: Product) {
        super.init(product)
        self.localizedPriceWithPeriod = localizedPrice
        self.callToAction = LString.premiumCallToActionBuyNow
        self.ctaSubtitle = nil
        self.conditions = [
            PricingPlanCondition(kind: .allPremiumFeatures, isIncluded: true),
            PricingPlanCondition(kind: .upcomingPremiumFeatures, isIncluded: true),
            PricingPlanCondition(kind: .updatesAndFixes, isIncluded: true),
            PricingPlanCondition(kind: .emailSupport, isIncluded: true),
            PricingPlanCondition(kind: .familySharing, isIncluded: false, infoURL: URL.AppHelp.familySharing),
        ]
        self.smallPrint = nil
    }
}
