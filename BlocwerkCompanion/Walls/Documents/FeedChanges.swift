import Foundation

/// One catch-up page (`/api/walls/{w}/changes`, `/api/v1/me/changes`): apply the events, continue after `next`; ask
/// again at once while `more`. A resync means events may be missing: reload the documents instead.
struct FeedChanges: Codable, Hashable, Sendable {
    let events: [FeedEnvelope]
    let next: String
    let resync: Bool
    let more: Bool
}
