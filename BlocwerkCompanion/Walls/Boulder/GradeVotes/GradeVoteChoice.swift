import Foundation

/// One thing to vote for, as its button names it.
struct GradeVoteChoice: Hashable, Sendable {
    let label: String
    let pick: GradeVotePick
}
