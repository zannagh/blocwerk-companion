import Foundation

/// A source that can list the reader's own attempts on a wall. The fixtures have none.
protocol MyAttemptsSource: Sendable {
    func myAttempts(wallId: UUID) async throws -> [AttemptRecord]
}
