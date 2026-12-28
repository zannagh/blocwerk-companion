import Foundation

/// One message of a grade discussion.
struct GradeDiscussionMessage: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    /// Nil where the reader may not see who wrote it.
    let authorId: UUID?
    let authorName: String
    let hasAvatar: Bool
    /// The author is one of the people who decide on the grade.
    let isDecider: Bool
    let text: String
    let createdAt: Date
    /// The reader may delete it: their own.
    let canDelete: Bool
}
