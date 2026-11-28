import Foundation

/// One write of the reader's own marks on a boulder, as it waits in the queue. Attempts and comments carry a
/// client request id, so a replay after a lost answer is stored once; the other writes set an absolute value.
enum MarkAction: Codable, Hashable, Sendable {
    case logAttempt(type: AscentType, requestId: UUID, at: Date)
    case setRating(stars: Int?)
    case setFavorite(Bool)
    case setProject(Bool)
    case addComment(text: String, requestId: UUID)
}
