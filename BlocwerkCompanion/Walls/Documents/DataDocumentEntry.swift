import Foundation

struct DataDocumentEntry: Codable, Hashable, Sendable {
    let kind: String
    /// The SHA-256 of its bytes: the `/d/{kind}/{sha}` to fetch.
    let sha: String
    let bytes: Int
    let cursor: String
}
