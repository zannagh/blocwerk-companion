import Foundation

/// The answer of every grade vote route.
struct GradeVotes: Codable, Hashable, Sendable {
    let laps: [GradeVoteBlock]
}
