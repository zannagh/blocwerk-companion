import Foundation

/// The activity log over the fixtures: a few rows made from the wall's boulders, so the pages can be looked at.
struct StubActivityLogService: ActivityLogService {
    let source: any WallDataSource

    func wall(_ wallId: UUID, page: Int, pageSize: Int) async throws -> ActivityLogPage {
        let boulders = try await source.wall(wallId).visibleBoulders
        let rows = boulders.enumerated().flatMap { index, boulder in
            [
                entry("BoulderCreated", by: boulder.setBy, boulder: boulder.id, at: boulder.createdAt),
                entry("AttemptLogged", by: "Sam Sender", boulder: boulder.id, details: index % 2 == 0 ? "Send" : "Flash",
                      at: boulder.createdAt.addingTimeInterval(3600)),
            ]
        } + [entry("MemberJoined", by: "Robin Dyno", at: Date().addingTimeInterval(-86_400))]
        return slice(rows.sorted { $0.timestamp > $1.timestamp }, page: page, pageSize: pageSize)
    }

    func boulder(_ wallId: UUID, boulderId: UUID, page: Int, pageSize: Int) async throws -> ActivityLogPage {
        let all = try await wall(wallId, page: 0, pageSize: 1000).items.filter { $0.boulderId == boulderId }
        return slice(all, page: page, pageSize: pageSize)
    }

    private func slice(_ rows: [ActivityEntry], page: Int, pageSize: Int) -> ActivityLogPage {
        let start = min(page * pageSize, rows.count)
        let items = Array(rows[start..<min(start + pageSize, rows.count)])
        return ActivityLogPage(items: items, totalCount: rows.count, page: page, pageSize: pageSize)
    }

    private func entry(
        _ type: String, by name: String, boulder: UUID? = nil, details: String? = nil, at moment: Date
    ) -> ActivityEntry {
        ActivityEntry(
            id: UUID(), type: type, userId: nil, userName: name, avatarUrl: nil, boulderId: boulder, details: details,
            timestamp: moment, subjectUserId: nil, subjectUserName: nil)
    }
}
