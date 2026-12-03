import Foundation

/// A live session on disk, with the account it belongs to (nil when that was not known yet).
struct StoredSession: Codable {
    let session: ClimbingSession
    let accountId: UUID?
}
