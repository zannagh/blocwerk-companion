import Foundation

/// One column of the votes on a grade.
struct GradeVoteColumn: Hashable, Sendable {
    /// The grade in the reader's scale.
    let label: String
    /// How many say so, the setter's grade counted as one.
    let count: Int
    let isSet: Bool
    let score: Int
}
