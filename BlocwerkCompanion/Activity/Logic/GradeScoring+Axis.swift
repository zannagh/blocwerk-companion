import Foundation

extension GradeScoring {
    private static let fontNames = [
        "2", "2+", "3", "3+", "4", "4+", "5", "5+", "6A", "6A+", "6B", "6B+", "6C", "6C+", "7A", "7A+", "7B", "7B+",
        "7C", "7C+", "8A", "8A+", "8B", "8B+", "8C", "8C+", "9A",
    ]

    /// Every Font grade with its score, lowest first: the boulder chart's axis.
    static var allScores: [(grade: String, score: Int)] {
        fontNames.map { ($0, score($0)) }.sorted { $0.score < $1.score }
    }
}
