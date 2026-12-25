import Foundation

/// The web look-over's words for one finding (`LookOverCopy` on the web): its chip, heading, what the update did, and
/// the answers' buttons.
enum LookOverCardCopy {
    static func chip(_ f: LookOverFinding) -> String {
        if f.isMissing, f.kind != .scanUnsure {
            return "Could not find"
        }
        switch f.kind {
        case .replacedByOther: return "Other hold here"
        case .notFound: return "Not found again"
        case .scanUnsure: return "Which hold is it?"
        case .possiblyRemoved: return "Possibly removed"
        case .unsureMatch: return "Unsure matches"
        case .suspectedMove: return "May have moved"
        case .sameSpot: return "Same spot"
        case .matchedToHandPlaced: return "Hand-placed, merged"
        case .handPlacedAmbiguous: return "Hand-placed, several"
        case .discardedDetection: return f.countsAsOpen ? "Discarded detections" : "Probably no holds"
        case .unsureLink: return "Linked, unsure"
        default: return "Conflicting new"
        }
    }

    static func heading(_ f: LookOverFinding) -> String {
        switch f.kind {
        case .replacedByOther: f.details.converted ? "Different hold on this spot" : "Another hold is here now"
        case .notFound: "Not found again"
        case .scanUnsure: "Which hold is it?"
        case .possiblyRemoved: "Possibly removed"
        case .unsureMatch: "Unsure match"
        case .suspectedMove: "May have moved"
        case .sameSpot: "Old and new hold on the same spot"
        case .matchedToHandPlaced: "Matched to hand-placed hold (now detected)"
        case .handPlacedAmbiguous: "Hand-placed hold, several detections"
        case .discardedDetection: "Discarded detection"
        case .unsureLink: "Same hold on both photos?"
        default: "New hold, conflicting evidence"
        }
    }

    /// The name of "it is fine as it is".
    static func settleLabel(_ f: LookOverFinding) -> String {
        if f.kind == .discardedDetection {
            return "Not a hold"
        }
        if f.isOpen, f.details.holdId == nil {
            return "Understood"
        }
        if f.isMissing {
            return "Still in its old place"
        }
        switch f.kind {
        case .unsureMatch: return "Same hold"
        case .suspectedMove: return "Not moved"
        case .replacedByOther: return f.details.converted ? "Keep this hold" : "Keep old hold here"
        case .notFound, .scanUnsure: return "Still there"
        case .possiblyRemoved: return "Keep hold"
        case .sameSpot: return "Both are there"
        case .matchedToHandPlaced: return "Merge is right"
        case .unsureLink: return "Yes"
        default: return "Understood"
        }
    }

    static func removeLabel(_ f: LookOverFinding) -> String {
        if f.isMissing {
            return "Not there any more"
        }
        return switch f.kind {
        case .notFound, .scanUnsure: "Gone"
        case .replacedByOther where !f.details.converted: "Old hold is gone"
        case .sameSpot: "Old hold is gone"
        default: "Remove hold"
        }
    }

    /// The button of an answer on this finding.
    static func button(_ f: LookOverFinding, _ answer: LookOverAnswerKind) -> String {
        switch answer {
        case .settle: settleLabel(f)
        case .addHold: "Add as a hold"
        case .unlink: "No, two holds"
        case .confirmMove: "It moved"
        case .differentHold: "Different hold"
        case .useNewHold: f.boulders.isEmpty ? "Merge into the new hold" : "Boulders should use the new hold"
        case .removeHold: removeLabel(f)
        default: answer.name
        }
    }

    /// "Used by A, B, C, D and 2 more" (names as the server gave them).
    static func names(_ f: LookOverFinding) -> String {
        let names = f.boulders.prefix(4).map(\.name).joined(separator: ", ")
        return f.boulders.count > 4 ? "\(names) and \(f.boulders.count - 4) more" : names
    }

    static func usedBy(_ count: Int) -> String {
        switch count {
        case 0: "No boulder uses it"
        case 1: "Used by 1 boulder"
        default: "Used by \(count) boulders"
        }
    }

    /// How many boulders use the hold, and which.
    static func boulderLine(_ f: LookOverFinding) -> String {
        f.boulders.isEmpty ? usedBy(0) : "\(usedBy(f.boulders.count)): \(names(f))"
    }

    /// The hold a line of the list is about.
    static func holdLabel(_ f: LookOverFinding) -> String {
        f.details.holdName.map { "The \($0) hold" } ?? "This hold"
    }

    /// The finish button while findings are open, and what it means.
    static func finishLabel(open: Int) -> String {
        open == 0 ? "Finish the look-over" : "Finish anyway — \(open) open"
    }

    static func finishQuestion(open: Int) -> String {
        guard open > 0 else {
            return "Finish the look-over? The wall is no longer shown as waiting for one."
        }
        return "\(open == 1 ? "1 finding is" : "\(open) findings are") still open. They stay listed, but the wall is no longer "
            + "shown as waiting for a look-over."
    }

    static func nothingOpen(filtered: Bool) -> String {
        filtered ? "Nothing is open in this group. Pick another one above." : "Every finding is answered."
    }

    /// The finding's photo answers ("It is this hold", "It is here") that need the photo: on the web for now.
    static let onTheWeb = "To point at the hold on the new photo (\"It is this hold\", \"It is here\"), answer it on the web."
}
