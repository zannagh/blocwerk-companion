import Foundation

/// A climb by grade the instance did not answer, kept in the queue.
struct KeptClimb: Equatable, Sendable {
    /// The queued write's id.
    let id: UUID
    let requestId: UUID
    let grade: String
    let type: AscentType
}
