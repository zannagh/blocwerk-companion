import Foundation

/// What a disputed grade of the vote answer counts as now, in the reader's scale.
struct GradeAverage: Hashable, Sendable {
    let label: String
    let score: Int
    /// The Font grade it counts as; nil while that is still the set grade.
    let countsAs: String?

    /// Nil unless the block is disputed and has a set grade.
    static func of(_ block: GradeVoteBlock, inBetween: Bool) -> GradeAverage? {
        guard block.disputed, let set = block.setGrade, let setLabel = block.setLabel else {
            return nil
        }
        let votes = block.votes.flatMap { Array(repeating: $0.grade, count: $0.count) }
        let own = DisputedGrade.countsAs(set: set, votes: votes, inBetween: inBetween)
        // The instance's rule wins where it says one: the app's own average is wrong at a gym's open top level.
        let counted = block.countsAs.map(\.grade) ?? own
        // Where the two differ, the line stands on the grade the caption names, not between the app's average.
        let score = counted == own ? DisputedGrade.score(set: set, votes: votes) : GradeScoring.score(counted ?? set)
        let label = GradeScale.label(counted ?? set, usesFont: GradeScale.isFont(setLabel) ?? true)
        return GradeAverage(label: label, score: score, countsAs: counted)
    }
}
