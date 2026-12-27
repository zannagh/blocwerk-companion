import Foundation

/// The body of `PUT .../sessions/{id}/time`, and the `from` of its answer: the start with its offset, and the length.
struct SessionTimeRequest: Codable, Equatable, Sendable {
    let startedAt: String
    let minutes: Int
}

/// What the instance answers to a change of day or length. `from` stays as the instance wrote it, so Undo sends back
/// exactly what was there.
struct SessionTimeMove: Decodable, Equatable, Sendable {
    let session: ClimbingSession
    let from: SessionTimeRequest
    /// How many climbs were after the new end and now sit at it; 0 from an answer without the count.
    let held: Int
    /// Undo puts everything back only when no climb was held. Without the word there is no Undo.
    let canUndo: Bool
    /// "Moved to Fri 18 Dec, 10:00 – 11:30.", shown as it is.
    let message: String

    init(session: ClimbingSession, from: SessionTimeRequest, held: Int = 0, canUndo: Bool, message: String) {
        self.session = session
        self.from = from
        self.held = held
        self.canUndo = canUndo
        self.message = message
    }

    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        session = try values.decode(ClimbingSession.self, forKey: .session)
        from = try values.decode(SessionTimeRequest.self, forKey: .from)
        held = try values.decodeIfPresent(Int.self, forKey: .held) ?? 0
        canUndo = try values.decodeIfPresent(Bool.self, forKey: .canUndo) ?? false
        message = try values.decode(String.self, forKey: .message)
    }

    /// This answer when the toast may offer Undo for it; nil when it may not.
    var undoOffer: SessionTimeMove? {
        canUndo ? self : nil
    }

    private enum CodingKeys: String, CodingKey {
        case session, from, held, canUndo, message
    }
}
