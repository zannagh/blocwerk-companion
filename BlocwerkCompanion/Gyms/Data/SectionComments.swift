import Foundation

/// A section boulder's comments, newest first.
struct SectionComments: Codable, Sendable {
    let comments: [CommentsDocumentComment]
    let total: Int
}
