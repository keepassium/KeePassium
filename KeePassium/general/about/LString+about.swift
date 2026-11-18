//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib

extension LString.About {
    static let feedbackSectionTitle = NSLocalizedString(
        "[About/Feedback/title]",
        value: "Feedback",
        comment: "Title of a section for contacting support and reviewing the app."
    )
    static let writeReviewTitle = NSLocalizedString(
        "[About/WriteReview/title]",
        value: "Do you like what you see?",
        comment: "Call to action to review the app. Is followed by 'Leave an App Store review.'"
    )
    static let writeReviewSubtitle = NSLocalizedString(
        "[About/WriteReview/subtitle]",
        value: "Leave an App Store review.",
        comment: "Call to action to review the app. Shown below 'Do you like what you see?'"
    )
    static let creditsSectionTitle = NSLocalizedString(
        "[About/Credits/title]",
        value: "Credits",
        comment: "Title of the list with acknowledgements."
    )
}
