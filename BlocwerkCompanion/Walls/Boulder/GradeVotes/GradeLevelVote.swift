import Foundation

/// How many say one of the gym's own grades.
struct GradeLevelVote: Codable, Hashable, Sendable {
    let id: UUID
    let name: String
    let count: Int
}
