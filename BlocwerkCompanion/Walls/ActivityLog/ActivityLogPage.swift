import Foundation

/// A page of an activity log, newest first.
struct ActivityLogPage: Codable, Equatable, Sendable {
    let items: [ActivityEntry]
    let totalCount: Int
    let page: Int
    let pageSize: Int
    /// The rows this iPhone saved, because the instance could not be reached: they may lack what was just sent.
    var isSaved = false

    private enum CodingKeys: String, CodingKey {
        case items, totalCount, page, pageSize
    }

    /// Whether an older page follows.
    var hasOlder: Bool {
        (page + 1) * pageSize < totalCount
    }
}
