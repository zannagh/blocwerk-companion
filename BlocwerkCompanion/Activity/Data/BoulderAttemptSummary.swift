import Foundation

/// A boulder in an activity: its best result and how many tries it took.
struct BoulderAttemptSummary: Codable, Hashable, Sendable {
    let boulderName: String
    let grade: String?
    /// `Attempt`, `Send` or `Flash`.
    let bestResult: String
    let attemptCount: Int
}
