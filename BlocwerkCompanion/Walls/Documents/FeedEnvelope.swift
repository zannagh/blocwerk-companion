import Foundation

/// One delivered feed event (envelope v1). The app reads only what decides a refetch: the kind, the wall and boulder
/// it is about, and its cursor. The payload is ignored; the documents are fetched again instead.
struct FeedEnvelope: Codable, Hashable, Sendable {
    let v: Int
    /// `"{epoch}.{tx}.{seq}"`: a reader continues after it.
    let cursor: String
    let wallId: UUID?
    let boulderId: UUID?
    let kind: String
    let entityId: UUID?
    let tombstone: Bool?
}
