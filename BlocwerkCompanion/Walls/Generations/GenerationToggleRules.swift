import Foundation

/// When the boulder page offers "Now" and "Then", as the web decides it (`BoulderReviseRules.OfferGenerationToggle`).
enum GenerationToggleRules {
    /// Whether the older state is worth reading at all: only a boulder that needs a look can be offered the switch.
    static func wantsThen(needsReview: Bool, isHistoric: Bool) -> Bool {
        needsReview || isHistoric
    }

    /// Only for a boulder that needs a look (marked for review, or historic), and while "Then" is up so it can be
    /// left. It needs an older state to show at all.
    static func offers(hasThen: Bool, needsReview: Bool, isHistoric: Bool, showingThen: Bool) -> Bool {
        hasThen && (needsReview || isHistoric || showingThen)
    }

    /// Whether the page opens on "Then": only when today's wall draws none of the boulder's holds, so "Now" would be
    /// an empty photo. A boulder whose holds were carried opens on "Now".
    static func opensOnThen(hasThen: Bool, drawnNow: Int) -> Bool {
        hasThen && drawnNow == 0
    }
}
