import Foundation

/// The answer of `POST /api/v1/me/sessions/{id}/finish`: the ended session and the history entry it became (none for
/// a very short or forgotten session).
struct SessionFinish: Codable, Hashable, Sendable {
    let session: ClimbingSession
    let activity: ActivityDetail?
}

extension SessionFinish: Identifiable {
    var id: UUID { session.id }

    /// Whether there is a history entry, on an instance that takes a rating for it.
    var canBeRated: Bool {
        activity.map { $0.effort != .unsupported || $0.sessionRating != .unsupported } ?? false
    }
}
