import Foundation

/// A boulder in an activity: its best result and how many tries it took.
struct BoulderAttemptSummary: Codable, Hashable, Sendable {
    let boulderName: String
    let grade: String?
    /// `Attempt`, `Send` or `Flash`.
    let bestResult: String
    let attemptCount: Int

    /// The grade beside the name; nil where there is none, or where the grade is the name (a climb logged by grade).
    var shownGrade: String? {
        grade.flatMap { $0.isEmpty || $0 == boulderName ? nil : $0 }
    }
}
