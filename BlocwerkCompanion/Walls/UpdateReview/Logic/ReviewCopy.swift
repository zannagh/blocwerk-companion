import Foundation

/// The web update review's words (`ReviewCopy` on the web): group names, questions, what happens when an item is left
/// alone, and the answers' buttons.
enum ReviewCopy {
    static func plural(_ count: Int, _ noun: String) -> String {
        "\(count) \(noun)\(count == 1 ? "" : "s")"
    }

    /// A group's name on its chip.
    static func group(_ group: ReviewGroup) -> String {
        switch group {
        case .unsure: "Unsure matches"
        case .handPlaced: "Hand-placed"
        case .replaced: "Another hold here"
        case .possiblyRemoved: "Possibly removed"
        case .conflicting3D: "3D sees a hold"
        case .notFound: "Not found"
        case .leftOut: "Left out"
        case .newHold: "New holds"
        case .moved: "Moved?"
        case .other: "Other"
        }
    }

    /// The question of an item.
    static func question(_ item: ReviewItem) -> String {
        let hold = hold(item)
        switch item.group {
        case .unsure: return "Is \(hold) the same hold on the new photo?"
        case .handPlaced: return "\(capital(hold)) was placed by hand and now sits on a detection. Merge the two?"
        case .replaced: return "Another hold sits where \(hold) was. Is the old hold still on the wall?"
        case .possiblyRemoved: return "The new photo shows bare wall where \(hold) was. Is it still there?"
        case .conflicting3D: return "The photo check left this detection out, but the 3D model sees a hold here. Is it a hold?"
        case .notFound: return "\(capital(hold)) was not found on the new photo. Is it still on the wall?"
        case .leftOut: return "The update left this detection out. Is it a hold?"
        case .newHold: return "Found on the new photo, not on the old one. Is it a hold?"
        case .moved, .other:
            return isMeasured(item) ? "Did \(hold) move? It was measured at a new spot: \(item.reason ?? "")." : "Did \(hold) move to this spot?"
        }
    }

    /// Why a left-out detection was left out, with the detector's confidence; nil for every other item.
    static func skipLine(_ item: ReviewItem) -> String? {
        guard item.group == .leftOut else {
            return nil
        }
        let sure = item.confidence.map { " · detector confidence \(String(format: "%.2f", $0))" } ?? ""
        return "Skipped because \(discardReason(item.reason))\(sure)\(item.leavesFinding ? " · may be a missed hold" : "")"
    }

    /// What happens when nobody answers, under the question.
    static func whenLeftAlone(_ item: ReviewItem) -> String {
        switch item.group {
        case .notFound: "Left alone, it stays where it was and the look-over asks again after Apply."
        case .leftOut where item.leavesFinding: "Left alone, it stays out; the look-over offers it again after Apply (it looks like a real hold)."
        case .leftOut: "Left alone, it stays out."
        case .newHold: "Left alone, it goes live as a new hold."
        case .moved where isMeasured(item): "Left alone, it is the same hold: it stays where it was and no boulder is marked."
        case .moved: "Left alone, the old hold stays where it was."
        case .conflicting3D: "Left alone, it stays out and the look-over asks again after Apply."
        default: "Left alone, the update does what it proposes and the look-over asks again after Apply."
        }
    }

    /// The note about an answered item: the answer, and who gave it when known.
    static func answered(_ item: ReviewItem) -> String {
        guard let given = item.answer else {
            return ""
        }
        return Self.answer(item, given) + (item.answeredBy.map { " · \($0)" } ?? "")
    }

    /// The triage's reason in words (the web's `LookOverCopy.DiscardReason`).
    static func discardReason(_ reason: String?) -> String {
        switch reason {
        case "SeenOnNeighbourPanel": "it is seen on the other panel"
        case "UnchangedSinceOldPhoto": "the spot looked unchanged since the old photo"
        case "KnownHoldIn3D": "the 3D model already has a hold there"
        case "OutsideOldPhoto": "the spot is outside the old photo"
        case "OnMarker": "a marker was or is on this spot"
        case "OnMarkerInNewPhoto": "it sits on a marker"
        case "OffWallIn3D": "in the 3D model the spot is off the wall"
        case "InsideCarriedHold": "it lies inside a hold that is already there (a second outline or a part of it)"
        case "OutsideWall": "it lies outside the wall, well beyond every hold on it"
        default: "the reason was not recorded"
        }
    }

    /// A carried hold the measurement says may have moved (not a look-alike suggestion).
    static func isMeasured(_ item: ReviewItem) -> Bool {
        item.key.hasPrefix("m-")
    }

    static func hold(_ item: ReviewItem) -> String {
        guard let name = item.holdName, !name.isEmpty else {
            return "this hold"
        }
        return "the \(name) hold"
    }

    static func capital(_ text: String) -> String {
        text.prefix(1).uppercased() + text.dropFirst()
    }
}
