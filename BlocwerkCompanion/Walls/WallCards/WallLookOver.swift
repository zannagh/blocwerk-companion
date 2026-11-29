import Foundation

/// `GET /api/v1/walls/{w}/look-over`: whether a wall update waits for a look-over, and its numbers for who may do it.
struct WallLookOver: Codable, Equatable, Sendable {
    let pending: Bool
    let openFindings: Int
    let canLookOver: Bool
    let bouldersMarked: Int
    let moreBoulders: Int
    let missingHolds: Int

    /// The web's headline for who may look over the wall.
    var headline: String {
        switch openFindings {
        case 0: "This wall was updated. Nothing is open any more."
        case 1: "This wall was updated. 1 finding is waiting for a look-over."
        default: "This wall was updated. \(openFindings) findings are waiting for a look-over."
        }
    }

    /// The web's line under it: the boulders it concerns, as counted.
    var hint: String {
        if openFindings == 0 {
            return "Every finding is answered or was replaced by a later update. Finish the look-over to take this notice off the wall."
        }
        let marked = bouldersMarked == 1 ? "1 boulder is marked for review" : "\(bouldersMarked) boulders are marked for review"
        let more = switch moreBoulders {
        case 0: ""
        case 1: "; 1 more uses a hold the update was unsure about"
        default: "; \(moreBoulders) more use a hold the update was unsure about"
        }
        let missing = switch missingHolds {
        case 0: ""
        case 1: " 1 hold was not found on the new photos and is not drawn on the wall."
        default: " \(missingHolds) holds were not found on the new photos and are not drawn on the wall."
        }
        return "Holds the update was unsure about, which nobody has checked yet. \(marked)\(more).\(missing)"
    }
}
