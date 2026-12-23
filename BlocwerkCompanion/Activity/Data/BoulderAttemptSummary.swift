import Foundation

/// A boulder in an activity: its best result and how many tries it took.
struct BoulderAttemptSummary: Codable, Hashable, Sendable {
    let boulderName: String
    let grade: String?
    /// `Attempt`, `Send` or `Flash`.
    let bestResult: String
    let attemptCount: Int
    /// The laps of the best result on a circuit, where stated.
    var laps: Int? = nil

    /// The grade beside the name; nil where there is none, or where the grade is the name (a climb logged by grade).
    var shownGrade: String? {
        grade.flatMap { $0.isEmpty || $0 == boulderName ? nil : $0 }
    }

    /// The grade is the name: climbs logged by grade, one row for each grade.
    var isByGrade: Bool {
        grade == boulderName
    }

    /// The name; for climbs by grade the grade in the reader's scale (the instance sends Font).
    func shownName(usesFont: Bool) -> String {
        isByGrade ? GradeScale.label(boulderName, usesFont: usesFont) : boulderName
    }
}
