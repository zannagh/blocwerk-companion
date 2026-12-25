import Foundation

/// A climb by grade that the gym's list may not have yet: waiting in the queue, or just sent and not read back.
struct QueuedGradeClimb: Equatable, Identifiable, Sendable {
    /// The queued write's id.
    let id: UUID
    let requestId: UUID
    let grade: String
    let type: AscentType
    let at: Date
    /// True while it waits to be sent; only then can it be taken back.
    let isWaiting: Bool

    init?(_ mark: QueuedMark, isWaiting: Bool) {
        guard case .logGrade(let grade, let type, _, _, let requestId, let at) = mark.action else {
            return nil
        }
        id = mark.id
        self.requestId = requestId
        self.grade = grade
        self.type = type
        self.at = at
        self.isWaiting = isWaiting
    }
}
