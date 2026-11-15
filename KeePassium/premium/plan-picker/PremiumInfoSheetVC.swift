//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

final class PremiumInfoSheetVC: UIViewController {
    enum Kind {
        case rentToOwn
        case versionPurchase
    }

    fileprivate struct Step {
        let symbolName: SymbolName
        let title: String
        let text: String
    }
    fileprivate struct Content {
        let subtitle: String
        let steps: [Step]
        let timelineItems: [PremiumTimelineView.Item]
    }

    private let kind: Kind

    init(kind: Kind) {
        self.kind = kind
        super.init(nibName: nil, bundle: nil)
        title = kind.title
        navigationItem.largeTitleDisplayMode = .always
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        setupContent(kind.content)
    }

    private func setupContent(_ content: Content) {
        let subtitleLabel = UILabel()
        subtitleLabel.text = content.subtitle
        subtitleLabel.font = .preferredFont(forTextStyle: .body)
        subtitleLabel.adjustsFontForContentSizeCategory = true
        subtitleLabel.textColor = .label
        subtitleLabel.numberOfLines = 0

        let contentStack = UIStackView()
        contentStack.axis = .vertical
        contentStack.spacing = 0
        contentStack.addArrangedSubview(subtitleLabel)

        contentStack.setCustomSpacing(8, after: subtitleLabel)
        content.steps.forEach {
            let content = UIListContentConfiguration
                .premiumInfoStepRow(symbolName: $0.symbolName, title: $0.title, description: $0.text)
            contentStack.addArrangedSubview(UIListContentView(configuration: content))
        }

        if let viewAboveTimeline = contentStack.arrangedSubviews.last {
            contentStack.setCustomSpacing(16, after: viewAboveTimeline)
        }
        if !content.timelineItems.isEmpty {
            let timelineView = PremiumTimelineView(
                header: LString.premiumExampleHeader,
                items: content.timelineItems)
            contentStack.addArrangedSubview(timelineView)
        }

        let scrollView = UIScrollView()
        scrollView.alwaysBounceVertical = false
        view.addSubview(scrollView)
        scrollView.addSubview(contentStack)

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            contentStack.topAnchor
                .constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 16),
            contentStack.bottomAnchor
                .constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -16),
            contentStack.centerXAnchor
                .constraint(equalTo: scrollView.frameLayoutGuide.centerXAnchor),
            contentStack.widthAnchor
                .constraint(equalTo: view.readableContentGuide.widthAnchor),
            scrollView.contentLayoutGuide.widthAnchor
                .constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
        ])
    }
}

fileprivate extension PremiumInfoSheetVC.Kind {
    var title: String {
        switch self {
        case .rentToOwn:
            return LString.premiumRentToOwnTitle
        case .versionPurchase:
            return LString.premiumHowItWorks
        }
    }

    var content: PremiumInfoSheetVC.Content {
        switch self {
        case .rentToOwn:
            return PremiumInfoSheetVC.Content(
                subtitle: LString.premiumRTOSheetSubtitle,
                steps: [
                    PremiumInfoSheetVC.Step(
                        symbolName: .circled1,
                        title: LString.premiumRTOStep1Title,
                        text: LString.premiumRTOStep1Text),
                    PremiumInfoSheetVC.Step(
                        symbolName: .circled2,
                        title: LString.premiumRTOStep2Title,
                        text: LString.premiumRTOStep2Text),
                    PremiumInfoSheetVC.Step(
                        symbolName: .circled3,
                        title: LString.premiumRTOStep3Title,
                        text: LString.premiumRTOStep3Text),
                ],
                timelineItems: Self.makeRentToOwnTimeline()
            )
        case .versionPurchase:
            return PremiumInfoSheetVC.Content(
                subtitle: LString.premiumVersionPurchaseSheetSubtitle,
                steps: [],
                timelineItems: Self.makeVersionPurchaseTimeline()
            )
        }
    }

    static func makeRentToOwnTimeline(
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [PremiumTimelineView.Item] {
        let monthsAtCancellation = 18
        guard let subscriptionEndDate = date(monthsFromNow: monthsAtCancellation, now: now, calendar: calendar),
              let keptVersionDate = date(monthsFromNow: monthsAtCancellation - 12, now: now, calendar: calendar)
        else {
            assertionFailure("Date math failed")
            return []
        }

        return [
            PremiumTimelineView.Item(
                title: LString.premiumExampleToday,
                description: LString.premiumRTOExampleSubscriptionStarts),
            PremiumTimelineView.Item(
                title: monthYearFormatter.string(from: subscriptionEndDate),
                description: LString.premiumRTOExampleSubscriptionEnds),
            PremiumTimelineView.Item(
                title: LString.premiumRTOExamplePeriodValue,
                description: LString.premiumRTOExamplePeriodName),
            PremiumTimelineView.Item(
                title: monthYearFormatter.string(from: keptVersionDate),
                description: LString.premiumRTOExampleKeepText),
        ]
    }

    static func makeVersionPurchaseTimeline(
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [PremiumTimelineView.Item] {
        guard let supportEndDate = date(monthsFromNow: 12, now: now, calendar: calendar) else {
            assertionFailure("Date math failed")
            return []
        }

        return [
            PremiumTimelineView.Item(
                title: LString.premiumExampleToday,
                description: LString.premiumVersionPurchaseExampleBuyText),
            PremiumTimelineView.Item(
                title: LString.premiumVersionPurchaseExampleLaterOn,
                description: LString.premiumVersionPurchaseExampleLaterText),
            PremiumTimelineView.Item(
                title: monthYearFormatter.string(from: supportEndDate),
                description: LString.premiumVersionPurchaseExampleSupportEndsText),
        ]
    }

    static var monthYearFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("MMMM yyyy")
        return formatter
    }

    static func date(monthsFromNow: Int, now: Date, calendar: Calendar) -> Date? {
        return calendar.date(byAdding: .month, value: monthsFromNow, to: now)
    }
}
