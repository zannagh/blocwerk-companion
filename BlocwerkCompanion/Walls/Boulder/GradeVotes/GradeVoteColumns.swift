import Foundation

/// The votes on a grade as columns, easiest first: every grade somebody gave, and the set one as one vote (the web's
/// `GradeVoteColumns`).
enum GradeVoteColumns {
    /// Grades that read the same to the reader (5+ and 6A are both V2) share a column.
    static func columns(_ block: GradeVoteBlock, isOpenTop: Bool = false) -> [GradeVoteColumn] {
        var votes = block.votes
        if !isOpenTop, let set = block.setGrade, let label = block.setLabel {
            votes.append(GradeVoteCount(grade: set, label: label, count: 1))
        }
        return Dictionary(grouping: votes, by: \.label)
            .map { label, group in
                GradeVoteColumn(
                    label: label, count: group.reduce(0) { $0 + $1.count }, isSet: !isOpenTop && label == block.setLabel,
                    score: group.map { GradeScoring.score($0.grade) }.min() ?? 0)
            }
            .sorted { $0.score < $1.score }
    }

    /// The columns in a gym's own levels: every level somebody gave, and the boulder's as one vote. The answer has the
    /// votes easiest first; the boulder's level goes in by the order of those its page offers.
    static func columns(_ levels: GradeLevelVotes, offered: [GradeLevel]) -> [GradeVoteColumn] {
        var votes = levels.votes
        if let set = levels.set {
            if let at = votes.firstIndex(where: { $0.id == set.id }) {
                votes[at] = GradeLevelVote(id: set.id, name: set.name, count: votes[at].count + 1)
            } else {
                let place = { (id: UUID) in offered.firstIndex { $0.id == id } }
                let own = place(set.id) ?? offered.count
                let at = votes.firstIndex { place($0.id).map { $0 > own } ?? false } ?? votes.count
                votes.insert(GradeLevelVote(id: set.id, name: set.name, count: 1), at: at)
            }
        }
        return votes.enumerated().map { at, vote in
            GradeVoteColumn(label: vote.name, count: vote.count, isSet: vote.id == levels.set?.id, score: at)
        }
    }

    /// Whether the columns are the gym's levels: not at an open top, where no level says what is harder (as on the web).
    static func byLevel(_ levels: GradeLevelVotes?, gym: GymVoteContext?) -> GradeLevelVotes? {
        gym?.isOpenTop == true ? nil : levels
    }

    /// The columns one reader sees: in the gym's levels, or in grades.
    static func shown(_ block: GradeVoteBlock, levels: GradeLevelVotes?, gym: GymVoteContext?) -> [GradeVoteColumn] {
        byLevel(levels, gym: gym).map { columns($0, offered: gym?.offered ?? []) }
            ?? columns(block, isOpenTop: gym?.isOpenTop == true)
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
