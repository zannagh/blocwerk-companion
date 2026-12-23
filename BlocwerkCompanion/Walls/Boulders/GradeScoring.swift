import Foundation

/// A grade's score for ordering and ranges (the server's `GradeScoring`): Font grades, V grades through the scale,
/// an in-between grade the mean of its neighbours.
/// Zero for no grade or one it does not know.
enum GradeScoring {
    private static let fontScores: [String: Int] = [
        "2": 2000, "2+": 2500, "3": 3000, "3+": 3500, "4": 4000, "4+": 4500, "5": 5000, "5+": 5670,
        "6A": 6000, "6A+": 6170, "6B": 6330, "6B+": 6500, "6C": 6670, "6C+": 6830,
        "7A": 7000, "7A+": 7170, "7B": 7330, "7B+": 7500, "7C": 7670, "7C+": 7830,
        "8A": 8000, "8A+": 8170, "8B": 8330, "8B+": 8500, "8C": 8760, "8C+": 8830, "9A": 9000,
    ]

    static func score(_ grade: String?) -> Int {
        guard let grade, !grade.isEmpty else {
            return 0
        }
        if let between = InBetweenGrades.neighbours(grade) {
            return (score(between.lower) + score(between.upper)) / 2
        }
        let font = grade.hasPrefix("V") ? GradeScale.toFont(grade) : grade
        return font.flatMap { fontScores[$0] } ?? 0
    }
}
