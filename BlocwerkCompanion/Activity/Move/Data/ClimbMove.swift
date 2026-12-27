import Foundation

/// The body of `PUT .../time`: `at` is an ISO 8601 instant; with `timeIsWallClock` its offset is ignored and it is the clock
/// time in the profile's zone.
struct ClimbMoveRequest: Codable, Equatable, Sendable {
    let at: String
    let timeIsWallClock: Bool
}

/// What the instance answers to a move. `from` and `to` stay as the instance wrote them, so Undo sends back exactly what was there.
struct ClimbMove: Decodable, Equatable, Sendable {
    let logId: UUID
    let from: String
    let fromIsWallClock: Bool
    let to: String
    let toIsWallClock: Bool
    let activityId: UUID?
    let sessionId: UUID?
    /// The entry it left was empty and is gone; the message says so in a second sentence.
    let oldRemoved: Bool
    /// "Moved to Sat 19 Dec at Blockhaus.", shown as it is.
    let message: String

    /// The same move the other way: the old time with its old convention.
    var undo: ClimbMoveRequest {
        ClimbMoveRequest(at: from, timeIsWallClock: fromIsWallClock)
    }
}
