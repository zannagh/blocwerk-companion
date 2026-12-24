import Foundation

/// How many people gave a boulder a grade, the setters' own not included.
struct GradeVoteCount: Codable, Hashable, Sendable {
    /// The Font grade.
    let grade: String
    /// The grade in the reader's scale.
    let label: String
    let count: Int
}
