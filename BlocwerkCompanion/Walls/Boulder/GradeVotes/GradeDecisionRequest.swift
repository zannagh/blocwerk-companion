import Foundation

/// The body of the setters' decision: keep the set grade, or move to `grade`, with what they saw when they took it.
struct GradeDecisionRequest: Encodable, Equatable, Sendable {
    let action: String
    let grade: String?
    let setGradeSeen: String?
    let votesSeen: [GradeSeenCount]
    let lap: Int

    init(block: GradeVoteBlock, moveTo: String?) {
        action = moveTo == nil ? "keep" : "move"
        grade = moveTo
        setGradeSeen = block.setGrade
        votesSeen = block.votes.map { GradeSeenCount(grade: $0.grade, count: $0.count) }
        lap = block.lap
    }
}
