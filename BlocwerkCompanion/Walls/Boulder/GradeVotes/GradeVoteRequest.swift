import Foundation

/// The body of a vote: a grade, or a level of a gym with its own grades. `setGradeSeen` is the set grade as the screen
/// showed it (left out for none): a change since then refuses the vote.
struct GradeVoteRequest: Encodable, Equatable, Sendable {
    let grade: String?
    let setGradeSeen: String?
    let lap: Int
    var levelId: UUID? = nil

    init(pick: GradeVotePick, on block: GradeVoteBlock) {
        switch pick {
        case .grade(let grade): self.init(grade: grade, setGradeSeen: block.setGrade, lap: block.lap)
        case .level(let level): self.init(grade: nil, setGradeSeen: block.setGrade, lap: block.lap, levelId: level)
        }
    }

    init(grade: String?, setGradeSeen: String?, lap: Int, levelId: UUID? = nil) {
        (self.grade, self.setGradeSeen, self.lap, self.levelId) = (grade, setGradeSeen, lap, levelId)
    }
}
