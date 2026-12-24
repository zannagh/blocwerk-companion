import Foundation

/// What a climb counts while its grade is disputed: the average of all votes, the set grade being one of them (the
/// server's `DisputedGrade` and `DisputedGradeLabel`).
enum DisputedGrade {
    /// How many whole grades away from the set grade a vote may count at most.
    static let furthestVote = 2

    private static let ladder = GradeScoring.fontScores.values.sorted()

    /// The points without a flash bonus; 0 without a set grade. A vote that is no known grade does not count.
    static func score(set: String?, votes: [String]) -> Int {
        let set = GradeScoring.score(set)
        guard set > 0 else {
            return 0
        }
        let middle = position(set)
        let range = score(at: middle - Double(furthestVote))...score(at: middle + Double(furthestVote))
        let counted = votes.map { GradeScoring.score($0) }.filter { $0 > 0 }
            .map { min(max($0, range.lowerBound), range.upperBound) } + [set]
        return Int((Double(counted.reduce(0, +)) / Double(counted.count)).rounded())
    }

    /// The Font grade nearest to that average, on a tie the one nearer to the set grade; in-between grades are
    /// candidates where the wall allows them. Nil while that is still the set grade, and without one.
    static func countsAs(set: String?, votes: [String], inBetween: Bool) -> String? {
        let average = score(set: set, votes: votes)
        guard average > 0 else {
            return nil
        }
        let own = GradeScoring.score(set)
        let between = inBetween ? InBetweenGrades.fontLadder.filter { InBetweenGrades.neighbours($0) != nil } : []
        let nearest = (Array(GradeScoring.fontScores.keys) + between).min { one, other in
            let (first, second) = (GradeScoring.score(one), GradeScoring.score(other))
            return (abs(first - average), abs(first - own)) < (abs(second - average), abs(second - own))
        }
        // The set grade need not be a candidate (an in-between one on a wall that no longer allows them).
        return nearest.flatMap { abs(GradeScoring.score($0) - average) < abs(own - average) ? $0 : nil }
    }

    /// Where a score stands on the ladder; between two rungs for one that lies between two grades.
    private static func position(_ score: Int) -> Double {
        guard let above = ladder.firstIndex(where: { $0 >= score }) else {
            return Double(ladder.count - 1)
        }
        return above == 0 ? 0 : Double(above) - Double(ladder[above] - score) / Double(ladder[above] - ladder[above - 1])
    }

    /// The score at a position, stopping at the ladder's ends.
    private static func score(at position: Double) -> Int {
        let inside = min(max(position, 0), Double(ladder.count - 1))
        let below = Int(inside.rounded(.down))
        let above = min(below + 1, ladder.count - 1)
        let between = Double(ladder[below]) + (inside - Double(below)) * Double(ladder[above] - ladder[below])
        return Int(between.rounded(.toNearestOrEven))
    }
}
