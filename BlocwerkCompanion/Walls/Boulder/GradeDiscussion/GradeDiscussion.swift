import Foundation

/// One round of disagreement about a boulder's grade. While it is open it is the discussion; once the setters decided
/// it is the last closed round, whose messages are empty unless they were asked for.
struct GradeDiscussion: Codable, Hashable, Sendable {
    let lap: Int
    let isOpen: Bool
    let setGrade: String?
    let openedAt: Date?
    let resolvedAt: Date?
    /// The grade the setters settled on.
    let resolvedGrade: String?
    let messageCount: Int
    let canPost: Bool
    let messages: [GradeDiscussionMessage]

    /// The decision moved the grade.
    var moved: Bool {
        guard let resolvedGrade else {
            return false
        }
        return resolvedGrade != setGrade
    }
}

/// The answer of every grade discussion route: nil where the grade was never disputed.
struct GradeDiscussionAnswer: Codable, Sendable {
    let discussion: GradeDiscussion?
}

/// The body of a message.
struct GradeDiscussionPost: Encodable, Equatable, Sendable {
    let text: String
    let lap: Int?
    let clientRequestId: UUID
}
