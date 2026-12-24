import Foundation

/// The web re-detect review's words (`RedetectCopy`).
enum RedetectText {
    static let keepLabel = "Keep mine"

    static func plural(_ count: Int, _ noun: String) -> String {
        "\(count) \(noun)\(count == 1 ? "" : "s")"
    }

    static func heading(_ p: RedetectProposal) -> String {
        switch p.kind {
        case "Split": "The detector sees \(p.detections.count) holds here"
        case "Merge": "These two look like the same hold recorded twice"
        case "Stack": "This hold sits on the larger one"
        case "NewHold" where !p.otherHoldIds.isEmpty: "A large hold with \(plural(p.otherHoldIds.count, "hold")) on it, not on the wall yet"
        case "NewHold": "A hold that is not on the wall yet"
        case "NotFound": "This hold was not found again"
        case "HandShape": "A different shape for a hold you placed or drew"
        default: "A different shape for this hold"
        }
    }

    static func detail(_ p: RedetectProposal) -> String {
        switch p.kind {
        case "Split":
            "Accepting gives the stored hold the shape of the largest one and adds the others as new holds. Name, colour and boulders stay with the stored hold."
        case "Merge": "Accepting merges them into one hold. The boulders of both move to it. A merge can be undone in the duplicate review."
        case "Stack": "Accepting records that it is mounted on the larger hold. Both stay two holds."
        case "NewHold": "It is not added unless you accept. Accepting adds it with a suggested colour."
        case "NotFound": "No boulder uses it and nobody named or coloured it. Accepting removes it."
        case "HandShape": "Accepting replaces your shape with the detected one. Name, colour and boulders stay. Its 3D shape is made again."
        default: "Accepting gives the hold the detected shape and position. Name, colour and boulders stay. Its 3D shape is made again."
        }
    }

    static func acceptLabel(_ p: RedetectProposal) -> String {
        switch p.kind {
        case "Split": "Split it"
        case "Merge": "Merge them"
        case "Stack": "Record it"
        case "NewHold": "Add the hold"
        case "NotFound": "Remove it"
        default: "Accept"
        }
    }

    static func keepLabel(for p: RedetectProposal) -> String {
        switch p.kind {
        case "NewHold": "Do not add"
        case "NotFound": "Keep it"
        case "Merge", "Stack": "Leave as it is"
        default: keepLabel
        }
    }

    static func why(_ doubt: String) -> String? {
        switch doubt {
        case "DropsPart": "The new shape leaves out part of the old one."
        case "MuchLarger": "The new shape is much larger than the old one."
        case "ThinPart": "The new shape is a thin strip or has a thin tail."
        case "TakesInAnotherHold": "The new shape reaches over another hold."
        case "PaleHold": "The hold hardly stands out from the wall."
        case "PiecesMissPart": "The pieces leave out part of the hold."
        default: nil
        }
    }

    static func earlier(_ earlier: RedetectEarlier?) -> String? {
        guard let earlier else {
            return nil
        }
        let on = earlier.when.map { " on \(GalleryFormat.date($0))" } ?? ""
        switch earlier.kind {
        case 0: return "You answered \"Not a hold\" here\(on)."
        case 2: return "You deleted a hold here\(on)."
        default: return "An update set this detection aside\(on) and nobody answered it."
        }
    }

    /// The web's captions of a card's two pictures.
    static func nowCaption(isEmpty: Bool) -> String {
        "On the wall now" + (isEmpty ? " (nothing)" : "")
    }

    static func thenCaption(isEmpty: Bool) -> String {
        "If you accept" + (isEmpty ? " (nothing)" : "")
    }

    static let noPictures = "No pictures here: the photo or the hold\u{2019}s outline could not be read."

    static func intro(_ plan: RedetectPlan) -> String {
        "\(plural(plan.proposals.count, "proposal")) for this photo. Nothing changes until you apply."
    }

    static func bulkLabel(_ count: Int) -> String {
        "Accept the \(count) safe shape \(count == 1 ? "update" : "updates")"
    }

    static func progress(answered: Int, total: Int, accepted: Int) -> String {
        "\(answered) of \(total) answered, \(accepted) accepted"
    }

    /// What an apply did, counted.
    static func applied(_ s: RedetectSummary) -> String {
        let parts = [(s.betterShapes, "better shape"), (s.newHolds, "new hold"), (s.merges.count, "merge"), (s.removed, "removed hold")]
            .filter { $0.0 > 0 }.map { plural($0.0, $0.1) }
        let done = parts.isEmpty ? "Nothing changed." : "Applied: " + parts.joined(separator: ", ") + "."
        return s.stale.isEmpty ? done : done + " \(plural(s.stale.count, "proposal")) left out: the hold changed since."
    }
}
