import Foundation

/// One grade of a boulder and what climbers say about it; a circuit has one per graded number of laps.
struct GradeVoteBlock: Codable, Hashable, Sendable {
    /// The number of laps; 1 except on a circuit.
    let lap: Int
    /// The setters' grade as stored, or nil.
    var setGrade: String?
    /// The same as the reader's scale names it.
    var setLabel: String?
    /// Somebody disagrees and the setters have not decided yet.
    var disputed = false
    /// The votes per grade, easiest first, without names and without the set grade.
    var votes: [GradeVoteCount] = []
    /// The other grade most people gave, while the setters have not decided. Nil when nothing waits.
    var leading: GradeLabel?
    /// The reader's own vote.
    var mine: GradeLabel?
    /// The next easier and harder grade that read differently to the reader.
    var below: GradeLabel?
    var above: GradeLabel?
    var canVote = false
    var canDecide = false
    /// What it counts as by the instance's own rule, a gym's open top level included; nil from an older instance.
    var countsAs: ServerCountsAs? = nil
    /// The same votes in the levels of a gym with its own grades.
    var levels: GradeLevelVotes? = nil
}
