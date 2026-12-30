import Foundation

/// The web look-over's words for its group actions (`LookOverCopy` on the web).
enum LookOverCopy {
    static let missingTitle = "Holds the update could not find"
    static let discardedTitle = "Discarded detections"

    static func plural(_ count: Int, _ noun: String) -> String {
        "\(count) \(noun)\(count == 1 ? "" : "s")"
    }

    static func groupTitle(_ kind: LookOverKind) -> String {
        switch kind {
        case .replacedByOther: "Another hold is here now"
        case .notFound: "Not found again"
        case .scanUnsure: "Which hold is it?"
        case .possiblyRemoved: "Possibly removed"
        case .unsureMatch: "Unsure matches"
        case .suspectedMove: "May have moved"
        case .sameSpot: "Old and new hold on the same spot"
        case .matchedToHandPlaced: "Hand-placed holds merged onto a detection"
        case .handPlacedAmbiguous: "Hand-placed holds with several detections"
        case .discardedDetection: discardedTitle
        case .unsureLink: "Linked across the two photos, unsure"
        default: "New holds with conflicting evidence"
        }
    }

    /// Under a section's title: how many of the kind are on boulders and how many there are in all.
    static func groupSub(onBoulders: Int, all: Int, open: Int, scope: LookOverScope) -> String {
        let counts = "\(onBoulders) on boulders · \(all) in all"
        return scope == .onBoulders && all > onBoulders ? "\(counts), \(open) open" : counts
    }

    static func leftOut(_ count: Int) -> String? {
        switch count {
        case 0: nil
        case 1: "1 more was left out, probably no hold"
        default: "\(count) more were left out, probably no holds"
        }
    }

    static func bulkRemoveLabel(_ count: Int) -> String {
        "Not there any more: the \(plural(count, "hold")) under a new hold that no boulder uses"
    }

    static func bulkRemoveQuestion(_ count: Int) -> String {
        let why = count == 1
            ? "It was not found by the update, lies under a hold the update found on the new photo and is used by no boulder."
            : "They were not found by the update and lie under a hold the update found on the new photo and are used by no boulder."
        return "Remove \(plural(count, "hold")) from the wall without looking at \(count == 1 ? "it" : "each")? \(why) "
            + "No boulder changes. This cannot be undone here."
    }

    static func unchangedTitle(_ count: Int) -> String {
        "\(plural(count, "hold")) that \(count == 1 ? "looks" : "look") unchanged"
    }

    static func unchangedKeepLabel(_ count: Int) -> String {
        count == 1 ? "Keep 1 hold" : "Keep all \(count)"
    }

    static func unchangedKeepQuestion(_ count: Int) -> String {
        let (them, checked) = count == 1 ? ("it is", "It was") : ("they are", "Each was")
        return "Keep \(plural(count, "hold")) as \(them)? \(checked) checked by comparing the old and the new photo, not by a person. "
            + "Open any you are unsure of first: it then leaves this group."
    }

    static func onOneHoldTitle(_ count: Int) -> String {
        "\(plural(count, "old hold")) \(count == 1 ? "lies" : "lie") on one new hold"
    }

    static func onOneHoldKeepLabel(_ count: Int) -> String {
        "Keep the \(plural(count, "old hold"))"
    }

    static func onOneHoldRemoveLabel(_ count: Int) -> String {
        "Remove the \(plural(count, "old hold"))"
    }

    static func onOneHoldKeepQuestion(_ count: Int) -> String {
        count == 1
            ? "Keep the 1 old hold as well as the new one? Choose this when the small hold is still there on the new hold."
            : "Keep all \(count) old holds as well as the new one? Choose this when the small holds are still there on the new hold."
    }

    static func onOneHoldRemoveQuestion(_ count: Int) -> String {
        "Remove the \(plural(count, "old hold")) from the wall and keep only the new one? No boulder uses \(count == 1 ? "it" : "them"). "
            + "This cannot be undone here."
    }

    static func bulkLabel(_ kind: LookOverKind, _ count: Int, scope: LookOverBulkScope) -> String {
        let matches = "\(count) unsure \(count == 1 ? "match" : "matches")"
        return switch (kind, scope) {
        case (.sameSpot, .withoutBoulders): "Keep both where no boulder uses the old hold (\(count))"
        case (.sameSpot, .onBoulders): "Keep both on the \(plural(count, "spot")) a boulder uses"
        case (.sameSpot, .all): "Keep both everywhere (\(count))"
        case (.unsureLink, .withoutBoulders): "Keep the \(plural(count, "link")) that no boulder uses"
        case (.unsureLink, .onBoulders): "Keep the \(plural(count, "link")) a boulder uses"
        case (.unsureLink, .all): count == 1
            ? "Keep the 1 link: same hold on both photos"
            : "Keep all \(count) links: same hold on both photos"
        case (_, .withoutBoulders): "Mark the \(matches) that no boulder uses as same hold"
        case (_, .onBoulders): "Mark the \(matches) on boulders as same hold"
        case (_, .all): count == 1 ? "Mark the \(matches) as same hold" : "Mark all \(matches) as same hold"
        }
    }

    static func bulkQuestion(_ kind: LookOverKind, _ count: Int, scope: LookOverBulkScope) -> String {
        let which = switch scope {
        case .all: ""
        case .withoutBoulders: " that no boulder uses"
        case .onBoulders: " that a boulder uses"
        }
        let each = count == 1 ? "it" : "each"
        if kind == .unsureLink {
            return "Keep \(plural(count, "link"))\(which) as the same hold on both photos without looking at \(each)? "
                + "Nothing changes on the wall; each answer can be undone on its card."
        }
        if kind == .sameSpot {
            return "Keep the old and the new hold on \(plural(count, "spot"))\(which) without looking at \(each)? No hold is "
                + "removed or merged; each answer can be undone on its card."
        }
        return "Mark \(count == 1 ? "1 unsure match" : "\(count) unsure matches")\(which) as the same hold without looking at "
            + "\(each)? No hold changes; boulders that were only marked because of one of these holds are cleared, and each "
            + "answer can be undone on its card."
    }

    static func addAllLabel(_ count: Int) -> String {
        count == 1
            ? "Add the 1 with confidence ≥ 0.9 that overlaps no hold"
            : "Add all \(count) with confidence ≥ 0.9 that overlap no hold"
    }

    static func addAllQuestion(_ count: Int) -> String {
        let each = count == 1 ? "It" : "Each"
        return "Add \(plural(count, "detection")) as \(count == 1 ? "a hold" : "holds")? \(each) gets its detected outline and a "
            + "suggested colour and is marked for review. A detection that overlaps a hold by then is skipped. \(each) can be "
            + "removed again in the hold editor."
    }

    static func notHoldsLabel(_ count: Int) -> String {
        count == 1 ? "Not a hold for the 1" : "Not a hold for all \(count)"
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
