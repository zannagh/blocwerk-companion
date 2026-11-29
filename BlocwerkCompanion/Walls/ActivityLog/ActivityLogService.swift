import Foundation

/// A wall's and a boulder's activity log, a page at a time.
protocol ActivityLogService: Sendable {
    func wall(_ wallId: UUID, page: Int, pageSize: Int) async throws -> ActivityLogPage
    func boulder(_ wallId: UUID, boulderId: UUID, page: Int, pageSize: Int) async throws -> ActivityLogPage
}
