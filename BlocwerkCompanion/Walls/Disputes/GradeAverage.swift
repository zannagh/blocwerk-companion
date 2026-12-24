import Foundation

/// What a disputed grade of the vote answer counts as now, in the reader's scale.
struct GradeAverage: Hashable, Sendable {
    let label: String
    let score: Int
    /// It reads differently from the set grade.
    let differs: Bool

    /// Nil unless the block is disputed and has a set grade.
    static func of(_ block: GradeVoteBlock, inBetween: Bool) -> GradeAverage? {
        guard block.disputed, let set = block.setGrade, let setLabel = block.setLabel else {
            return nil
        }
        let votes = block.votes.flatMap { Array(repeating: $0.grade, count: $0.count) }
        let counted = DisputedGrade.countsAs(set: set, votes: votes, inBetween: inBetween) ?? set
        let label = GradeScale.label(counted, usesFont: GradeScale.isFont(setLabel) ?? true)
        return GradeAverage(label: label, score: DisputedGrade.score(set: set, votes: votes), differs: label != setLabel)
    }
}
