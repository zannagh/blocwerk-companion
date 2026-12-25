import Foundation

/// What the update did about a finding's hold, what an answer will do (asked first), and what it did.
extension LookOverCardCopy {
    static func detail(_ f: LookOverFinding) -> String {
        if f.kind == .discardedDetection {
            let sure = f.confidence.map { " Detector confidence \(String(format: "%.2f", $0))." } ?? ""
            let covered = f.overlap >= 0.05 ? " A hold on the wall covers \(Int((f.overlap * 100).rounded())) % of it." : " No hold on the wall is on this spot."
            return "The update detected this and left it out: \(ReviewCopy.discardReason(f.details.discardReason)).\(sure)\(covered)"
        }
        if f.isOpen, f.details.holdId == nil, f.kind != .conflictingNew {
            return "This hold is no longer on the wall as the update left it. Nothing is left to decide."
        }
        return holdDetail(f, hold: f.details.holdName.map { "the \($0) hold" } ?? "this hold")
    }

    private static func holdDetail(_ f: LookOverFinding, hold: String) -> String {
        switch f.kind {
        case .replacedByOther where f.details.converted:
            "You said this is not the hold that was here before. It is marked as changed and the boulders that use it are marked for review. Keep it, or remove it from the wall."
        case .replacedByOther:
            "To the update, the hold on this spot looks different from \(hold) that was here. It kept the old hold in place and added the other one as a new hold."
        case .scanUnsure: "The scan could not say for certain which hold this is now. It stays as it was until you answer."
        case .notFound: "The update did not find \(hold) again on the new photo. It was kept where it was."
        case .possiblyRemoved:
            "The update did not find \(hold) again, and to it the spot looks like bare wall on the new photo and in the 3D model. It was kept where it was."
        case .unsureMatch: "The update carried \(hold) onto a detection that may not be the same hold. Compare the two photos."
        case .suspectedMove:
            "Measured on the 3D model, \(hold) may have moved since the last photos. Nothing was changed and no boulder was marked. Compare the two photos."
        case .sameSpot:
            "The update did not find \(hold) again and kept it where it was, and it detected a new hold on the same spot. Both are on the wall now."
        case .matchedToHandPlaced:
            "A hold placed by hand was merged onto a detected hold: it kept its boulders and settings and took the detection's position and outline. "
                + "It cannot be split again from here; if the merge is wrong, correct the hold in the hold editor."
        case .unsureLink:
            "The update linked \(hold) to the hold the other photo shows on this spot, without being sure they are one hold. "
                + "Linked holds count as one hold. Compare the two photos: keep the link, or keep them as two holds."
        case .handPlacedAmbiguous:
            "More than one detection sits on this hand-placed hold. Nothing was merged and the hold stayed as it was. Remove a surplus detection in the hold editor."
        default:
            "The photo check left a detection out here, while the 3D model suggests a hold. Nothing was added. If there is a hold, add it in the hold editor."
        }
    }

    /// Asked before an answer that changes the wall or marks boulders.
    static func question(_ f: LookOverFinding, _ answer: LookOverAnswerKind) -> String {
        let count = f.boulders.count
        let marked = count == 0 ? "No current boulder uses it" : "\(ReviewCopy.plural(count, "boulder")) (\(names(f))) \(count == 1 ? "is" : "are") marked for review"
        switch answer {
        case .confirmMove: return "The hold moved? It is marked as changed. \(marked). Nothing is removed. This cannot be undone here."
        case .differentHold:
            return "Not the hold that was here before? The hold is marked as changed. \(marked); boulders that use the same hold on a neighbouring panel are marked too. Nothing is removed. This cannot be undone here."
        case .useNewHold:
            let undo = "The old hold is removed. A wall admin can undo this under Wall settings, Possible duplicate holds."
            return count == 0 ? "Merge the old hold into the new hold on this spot? \(undo)"
                : "\(ReviewCopy.plural(count, "boulder")) (\(names(f))) use\(count == 1 ? "s" : "") the old hold and use the new hold from now on, with the same mark. \(undo)"
        case .removeHold:
            guard count > 0 else {
                return "Remove this hold from the wall? No current boulder uses it. This cannot be undone here."
            }
            let (them, become) = count == 1 ? ("it", "it becomes") : ("them", "they become")
            return "Remove this hold from the wall? \(ReviewCopy.plural(count, "boulder")) use\(count == 1 ? "s" : "") it (\(names(f))). "
                + "The hold is taken off \(them) and \(become) historic: kept for the record, no longer among the current boulders. This cannot be undone here."
        default: return button(f, answer) + "?"
        }
    }

    /// How an answered finding was answered, and by whom.
    static func answered(_ f: LookOverFinding) -> String {
        let what = answer(f)
        guard f.status != 3, let who = f.details.answeredBy else {
            return what
        }
        return "\(what) · \(who)"
    }

    /// How it was answered, without the name.
    static func answer(_ f: LookOverFinding) -> String {
        if f.status == 3 {
            return closed(f.details.closedReason)
        }
        return switch f.details.answer {
        case .reassign: "Is a hold on the new photo"
        case .moved: "Moved to where it is"
        case .removeHold: "Hold removed"
        case .useNewHold: f.details.newHoldBoulders != nil ? "Some boulders use the new hold" : "Merged into the new hold"
        case .addHold: "Added as a hold"
        case .unlink: "Two holds"
        case .confirmMove: "It moved"
        default: f.keptAtUpdate ? "Still in its old place" : settleLabel(f)
        }
    }

    static func closed(_ reason: Int?) -> String {
        switch reason {
        case 0: "Hold removed in the hold editor"
        case 1: "Hold merged in the duplicate review"
        case 3: "A hold was added here in the hold editor"
        default: "Hold checked in the hold editor"
        }
    }
}
