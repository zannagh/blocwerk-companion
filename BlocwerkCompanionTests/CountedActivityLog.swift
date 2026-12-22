import Foundation
@testable import Blocwerk

/// A log of so many rows, which can lose one.
actor CountedActivityLog: ActivityLogService {
    private var rows: [ActivityEntry]

    init(total: Int) {
        rows = (0..<total).map { _ in
            ActivityEntry(
                id: UUID(), type: "AttemptLogged", userId: nil, userName: "Sam", avatarUrl: nil, boulderId: nil,
                details: "Send", timestamp: .now, subjectUserId: nil, subjectUserName: nil)
        }
    }

    func removeOne() {
        rows.removeLast()
    }

    func wall(_ wallId: UUID, page: Int, pageSize: Int) async throws -> ActivityLogPage {
        let start = min(page * pageSize, rows.count)
        let items = Array(rows[start..<min(start + pageSize, rows.count)])
        return ActivityLogPage(items: items, totalCount: rows.count, page: page, pageSize: pageSize)
    }

    func boulder(_ wallId: UUID, boulderId: UUID, page: Int, pageSize: Int) async throws -> ActivityLogPage {
        try await wall(wallId, page: page, pageSize: pageSize)
    }
}
