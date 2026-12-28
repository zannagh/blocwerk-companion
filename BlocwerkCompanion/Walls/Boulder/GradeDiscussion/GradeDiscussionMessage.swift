import Foundation

/// One message of a grade discussion.
struct GradeDiscussionMessage: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    /// Nil where the reader may not see who wrote it; the instance's empty id (a made-up name in a gym) reads as nil.
    let authorId: UUID?
    let authorName: String
    let hasAvatar: Bool
    /// The author is one of the people who decide on the grade.
    let isDecider: Bool
    let text: String
    let createdAt: Date
    /// The reader may delete it: their own.
    let canDelete: Bool

    /// The empty id the instance gives a made-up name.
    private static let unknown = UUID(uuidString: "00000000-0000-0000-0000-000000000000")

    init(
        id: UUID, authorId: UUID?, authorName: String, hasAvatar: Bool, isDecider: Bool, text: String, createdAt: Date,
        canDelete: Bool
    ) {
        self.id = id
        self.authorId = authorId == Self.unknown ? nil : authorId
        self.authorName = authorName
        self.hasAvatar = hasAvatar
        self.isDecider = isDecider
        self.text = text
        self.createdAt = createdAt
        self.canDelete = canDelete
    }

    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try values.decode(UUID.self, forKey: .id), authorId: try values.decodeIfPresent(UUID.self, forKey: .authorId),
            authorName: try values.decode(String.self, forKey: .authorName),
            hasAvatar: try values.decode(Bool.self, forKey: .hasAvatar),
            isDecider: try values.decode(Bool.self, forKey: .isDecider), text: try values.decode(String.self, forKey: .text),
            createdAt: try values.decode(Date.self, forKey: .createdAt), canDelete: try values.decode(Bool.self, forKey: .canDelete))
    }
}
