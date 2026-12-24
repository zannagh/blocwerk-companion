import Foundation

/// The votes on a grade as columns, easiest first: every grade somebody gave, and the set one as one vote (the web's
/// `GradeVoteColumns`).
enum GradeVoteColumns {
    /// Grades that read the same to the reader (5+ and 6A are both V2) share a column.
    static func columns(_ block: GradeVoteBlock) -> [GradeVoteColumn] {
        var votes = block.votes
        if let set = block.setGrade, let label = block.setLabel {
            votes.append(GradeVoteCount(grade: set, label: label, count: 1))
        }
        return Dictionary(grouping: votes, by: \.label)
            .map { label, group in
                GradeVoteColumn(
                    label: label, count: group.reduce(0) { $0 + $1.count }, isSet: label == block.setLabel,
                    score: group.map { GradeScoring.score($0.grade) }.min() ?? 0)
            }
            .sorted { $0.score < $1.score }
    }

    /// Where a score stands among the columns: after which one, and how far towards the next (0 to 1).
    static func place(_ columns: [GradeVoteColumn], score: Int) -> (column: Int, towards: Double) {
        var at = 0
        while at < columns.count - 1 && columns[at + 1].score <= score {
            at += 1
        }
        if at >= columns.count - 1 || score <= columns[at].score {
            return (at, 0)
        }
        return (at, Double(score - columns[at].score) / Double(columns[at + 1].score - columns[at].score))
    }

    /// The columns for a screen reader: "6B+ 1, the setter's grade; 6C 2".
    static func inWords(_ columns: [GradeVoteColumn]) -> String {
        columns.map { "\($0.label) \($0.count)\($0.isSet ? ", the setter's grade" : "")" }.joined(separator: "; ")
    }
}
