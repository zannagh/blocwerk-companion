import Foundation

/// The web look-over's words for its group actions (`LookOverCopy` on the web).
enum LookOverCopy {
    static let missingTitle = "Holds the update could not find"
    static let discardedTitle = "Discarded detections"

    static func plural(_ count: Int, _ noun: String) -> String {
        "\(count) \(noun)\(count == 1 ? "" : "s")"
    }

    static func groupTitle(_ kind: LookOverKind) -> String {
        kind == .sameSpot ? "Old and new hold on the same spot" : "Unsure matches"
    }

    static func bulkRemoveLabel(_ count: Int) -> String {
        "Not there any more: the \(plural(count, "hold")) under a new hold that no boulder uses"
    }

    static func bulkRemoveQuestion(_ count: Int) -> String {
        "Remove \(plural(count, "hold")) from the wall without looking at each? They were not found by the update and lie "
            + "under a hold the update found on the new photo and are used by no boulder. No boulder changes. This cannot be undone here."
    }

    static func unchangedTitle(_ count: Int) -> String {
        "\(plural(count, "hold")) that look unchanged"
    }

    static func unchangedKeepLabel(_ count: Int) -> String {
        "Keep all \(count)"
    }

    static func unchangedKeepQuestion(_ count: Int) -> String {
        "Keep \(plural(count, "hold")) as they are? Each was checked by comparing the old and the new photo, not by a person. "
            + "Open any you are unsure of first: it then leaves this group."
    }

    static func onOneHoldKeepQuestion(_ count: Int) -> String {
        "Keep all \(count) old holds as well as the new one? Choose this when the small holds are still there on the new hold."
    }

    static func onOneHoldRemoveQuestion(_ count: Int) -> String {
        "Remove the \(count) old holds from the wall and keep only the new one? No boulder uses them. This cannot be undone here."
    }

    static func bulkLabel(_ kind: LookOverKind, _ count: Int, withoutBoulders: Bool) -> String {
        switch (kind, withoutBoulders) {
        case (.sameSpot, true): "Keep both where no boulder uses the old hold (\(count))"
        case (.sameSpot, false): "Keep both everywhere (\(count))"
        case (_, true): "Mark the \(count) unsure matches that no boulder uses as same hold"
        default: "Mark all \(count) unsure matches as same hold"
        }
    }

    static func bulkQuestion(_ kind: LookOverKind, _ count: Int, withoutBoulders: Bool) -> String {
        let scope = withoutBoulders ? " that no boulder uses" : ""
        if kind == .sameSpot {
            return "Keep the old and the new hold on \(plural(count, "spot"))\(scope) without looking at each? No hold is "
                + "removed or merged; each answer can be undone on its card."
        }
        return "Mark \(count == 1 ? "1 unsure match" : "\(count) unsure matches")\(scope) as the same hold without looking at "
            + "each? No hold changes; boulders that were only marked because of one of these holds are cleared, and each "
            + "answer can be undone on its card."
    }

    static func addAllLabel(_ count: Int) -> String {
        "Add all \(count) with confidence ≥ 0.9 that overlap no hold"
    }

    static func addAllQuestion(_ count: Int) -> String {
        "Add \(plural(count, "detection")) as \(count == 1 ? "a hold" : "holds")? Each gets its detected outline and a "
            + "suggested colour and is marked for review. A detection that overlaps a hold by then is skipped. Each can be "
            + "removed again in the hold editor."
    }

    static func notHoldsQuestion(_ count: Int) -> String {
        "Leave out \(plural(count, "detection")) that a hold on the wall already covers? Nothing on the wall changes."
    }

    /// What a group action did: the web's sentence after each kind.
    static func done(_ action: LookOverGroupAction, _ result: LookOverBulkResult) -> String {
        let all = result.settled >= result.asked
        switch action.kind {
        case .removeUnused:
            return all ? "\(plural(result.settled, "hold")) removed."
                : "\(result.settled) of \(result.asked) holds removed; the others were answered meanwhile, or a boulder uses them by now."
        case .addDetections:
            return all ? "\(plural(result.settled, "hold")) added."
                : "\(plural(result.settled, "hold")) added; \(result.asked - result.settled) skipped because a hold is on the spot by now or it was answered meanwhile."
        case .keepUnchanged:
            return all ? "\(plural(result.settled, "hold")) kept."
                : "\(result.settled) of \(result.asked) holds kept; the others were answered meanwhile, or a boulder uses them by now."
        case .settle:
            return all ? "\(result.settled) answered."
                : "\(result.settled) of \(result.asked) were answered now; the others had been answered meanwhile, or a boulder uses their hold by now."
        }
    }
}
