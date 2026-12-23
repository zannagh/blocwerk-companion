import Foundation

/// `GET /api/v1/walls/{w}/look-over`: whether a wall update waits for a look-over, and its numbers for who may do it.
struct WallLookOver: Codable, Equatable, Sendable {
    let pending: Bool
    let openFindings: Int
    let canLookOver: Bool
    let bouldersMarked: Int
    let moreBoulders: Int
    let missingHolds: Int
    /// The holds a new wall's first scan put on it while nobody has checked them; nil otherwise, and from an older server.
    var uncheckedHolds: Int?

    /// The web's headline: for who may look over the wall the open findings, for everyone else that it was updated.
    var headline: String {
        if let holds = uncheckedHolds {
            return holds == 1 ? "1 hold found, nobody has checked it yet." : "\(holds) holds found, nobody has checked them yet."
        }
        guard canLookOver else {
            return "This wall was updated recently."
        }
        return updateHeadline
    }

    /// The web's line under it.
    var hint: String {
        switch (canLookOver, uncheckedHolds) {
        case (true, .some): "Delete what is not a hold and add what is missing.\(moreQuestions)"
        case (true, .none): updateHint
        case (false, .some): "They come from the wall's 3D scan. Some may not be real holds."
        case (false, .none): "Some boulders may be marked for review until the update has been looked over."
        }
    }

    private var moreQuestions: String {
        switch openFindings {
        case 0: ""
        case 1: " For 1 more question, look over the wall."
        default: " For \(openFindings) more questions, look over the wall."
        }
    }

    private var updateHeadline: String {
        switch openFindings {
        case 0: "This wall was updated. Nothing is open any more."
        case 1: "This wall was updated. 1 finding is waiting for a look-over."
        default: "This wall was updated. \(openFindings) findings are waiting for a look-over."
        }
    }

    /// The boulders the open findings concern, as counted.
    private var updateHint: String {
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
