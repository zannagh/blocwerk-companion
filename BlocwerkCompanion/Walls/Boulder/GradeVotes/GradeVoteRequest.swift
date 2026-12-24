import Foundation

/// The body of a vote. `setGradeSeen` is the set grade as the screen showed it (left out for none): a change since then
/// refuses the vote.
struct GradeVoteRequest: Encodable, Equatable, Sendable {
    let grade: String
    let setGradeSeen: String?
    let lap: Int
}
