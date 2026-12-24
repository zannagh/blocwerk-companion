import Foundation

/// A grade and how the reader's scale writes it.
struct GradeLabel: Codable, Hashable, Sendable {
    /// The Font grade.
    let grade: String
    let label: String
}
