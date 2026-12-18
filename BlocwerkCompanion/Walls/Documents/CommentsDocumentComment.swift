import Foundation

struct CommentsDocumentComment: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    let boulderId: UUID
    let author: FeedActor
    let text: String
    let createdAt: Date
    var isVisitorSkeleton: Bool? = nil
}
