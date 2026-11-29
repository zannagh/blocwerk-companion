import Foundation

/// A page of an activity log, newest first.
struct ActivityLogPage: Codable, Equatable, Sendable {
    let items: [ActivityEntry]
    let totalCount: Int
    let page: Int
    let pageSize: Int

    /// Whether an older page follows.
    var hasOlder: Bool {
        (page + 1) * pageSize < totalCount
    }
}
