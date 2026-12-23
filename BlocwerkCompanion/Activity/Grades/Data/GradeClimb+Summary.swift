import Foundation

extension GradeClimb {
    /// One row for each grade as a day lists them, the grade climbed last first: its best result and how many climbs.
    static func summaries(of climbs: [GradeClimb]) -> [BoulderAttemptSummary] {
        var grades: [String] = []
        for climb in climbs.reversed() where !grades.contains(climb.grade) {
            grades.append(climb.grade)
        }
        return grades.map { grade in
            let types = climbs.filter { $0.grade == grade }.map(\.type)
            let best = [AscentType.flash, .send].first(where: types.contains) ?? .attempt
            return BoulderAttemptSummary(boulderName: grade, grade: grade, bestResult: best.rawValue, attemptCount: types.count)
        }
    }
}
