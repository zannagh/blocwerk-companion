import Foundation

/// The words of a missing hold on the photo.
extension LookOverCardCopy {
    static let photoMissing = "The photo of this panel could not be loaded."
    static let noHoldsRoute = "This instance does not show the holds of a photo to the app yet."
    static let notOnPhoto = "This hold is not on this photo any more, so it cannot be pointed at. Answer it below, or skip it."
    static let allPointedAt = "No hold is left to point at."
    /// `LookOverFailure.unknown` for a page with nothing to pull down: its button reads again.
    static let unknownHere = "It is not known whether the answer arrived. Read the findings again before going on."

    static func pointQuestion(_ f: LookOverFinding) -> String {
        f.kind == .scanUnsure
            ? "The scan could not tell which new hold this is. Which one is it, or is it gone?"
            : "The update could not find this hold. Is it still on the wall? If so, where?"
    }

    static func tapHint(canReassign: Bool) -> String {
        canReassign
            ? "Tap the hold it is, or the bare wall where it is now. The dashed line is where it was."
            : "Tap the wall where the hold is now. The dashed line is where it was. Only a wall admin can say that it is one of "
                + "the holds on the photo."
    }

    /// Asked before "It is this hold" or "It is here".
    static func placeQuestion(_ f: LookOverFinding, _ place: LookOverPlace) -> String {
        let count = f.boulders.count
        guard place.holdId != nil else {
            let boulders = count == 0 ? "" : " and its \(count == 1 ? "boulder" : "boulders")"
            return "Is the hold here now? It moves here with its outline\(boulders), and is marked for review."
        }
        let merged = "Is it this hold? The old hold is merged into it"
        guard count > 0 else {
            return "\(merged)."
        }
        return "\(merged), and \(ReviewCopy.plural(count, "boulder")) (\(names(f))) use\(count == 1 ? "s" : "") it from now on."
    }

    static func placeNote(_ place: LookOverPlace) -> String {
        place.holdId != nil
            ? "A wall admin can undo this under Wall settings, Possible duplicate holds."
            : "This cannot be undone here."
    }

    static func placeConfirm(_ place: LookOverPlace) -> String {
        place.holdId != nil ? "It is this hold" : "It is here"
    }
}
