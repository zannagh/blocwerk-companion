import Foundation

/// The `comments` document: every comment on the wall's boulders the reader may see.
struct CommentsDocument: Codable, Hashable, Sendable {
    let v: Int
    let wallId: UUID
    let comments: [CommentsDocumentComment]
}
