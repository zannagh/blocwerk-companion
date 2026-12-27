import Foundation

/// One write of the reader's on a boulder, as it waits in the queue: their marks, or the boulder itself (a setter's
/// create or revise). Attempts and comments carry a
/// client request id, so a replay after a lost answer is stored once; the other writes set an absolute value, and
/// a delete of something already gone counts as done.
enum MarkAction: Codable, Hashable, Sendable {
    /// `laps`: of a send or flash on a circuit, else nil (as in a queue stored before circuits). `pastSessionId`: the past
    /// session open for logging it goes into, else nil: then it keeps its own time `at`.
    case logAttempt(type: AscentType, requestId: UUID, at: Date, laps: Int? = nil, pastSessionId: UUID? = nil)
    case setRating(stars: Int?)
    case setFavorite(Bool)
    case setProject(Bool)
    case addComment(text: String, requestId: UUID)
    case deleteAttempt(id: UUID)
    case deleteComment(id: UUID)
    case createBoulder(BoulderDraft, requestId: UUID)
    /// The form's boulder and the boulder as it loaded (nil sends every field).
    case reviseBoulder(BoulderDraft, original: BoulderDraft?, requestId: UUID)
    /// A climb logged by its grade, in a gym or in none (`gymId` nil); `sessionId` only for one of a past session.
    case logGrade(grade: String, type: AscentType, gymId: UUID?, sessionId: UUID?, requestId: UUID, at: Date)

    /// The boulder's activity gains or loses an own log with it, or the reader's climbs by grade gain one.
    var changesActivity: Bool {
        switch self {
        case .logAttempt, .deleteAttempt, .logGrade: true
        default: false
        }
    }

    var isDelete: Bool {
        switch self {
        case .deleteAttempt, .deleteComment, .setRating(nil): true
        default: false
        }
    }
}
