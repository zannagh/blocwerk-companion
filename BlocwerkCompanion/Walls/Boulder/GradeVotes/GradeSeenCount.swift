import Foundation

/// One grade's votes as the setter saw them when deciding.
struct GradeSeenCount: Encodable, Equatable, Sendable {
    let grade: String
    let count: Int
}
