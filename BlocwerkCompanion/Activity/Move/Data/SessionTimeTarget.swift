import Foundation

/// A session added afterwards that "Change day or length" was tapped on, with the times the sheet starts from.
struct SessionTimeTarget: Equatable, Identifiable, Sendable {
    let id: UUID
    let startedAt: Date
    let endedAt: Date

    init(id: UUID, startedAt: Date, endedAt: Date) {
        self.id = id
        self.startedAt = startedAt
        self.endedAt = endedAt
    }

    /// Nil for a session without an end: it is not one added afterwards.
    init?(_ session: ClimbingSession) {
        guard let end = session.endedAt else {
            return nil
        }
        self.init(id: session.id, startedAt: session.startedAt, endedAt: end)
    }

    var minutes: Int {
        Int((endedAt.timeIntervalSince(startedAt) / 60).rounded())
    }
}
