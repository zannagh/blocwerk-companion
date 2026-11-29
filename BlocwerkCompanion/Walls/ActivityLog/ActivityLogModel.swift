import Foundation
import Observation

/// One activity log, a page at a time, as the web's Newer and Older buttons page it. The last page read stays when a
/// read fails, with the failure shown.
@MainActor
@Observable
final class ActivityLogModel {
    let wallId: UUID
    /// Nil for the wall's log.
    let boulderId: UUID?
    let pageSize: Int
    private(set) var current: ActivityLogPage?
    private(set) var failure: String?

    init(wallId: UUID, boulderId: UUID? = nil, pageSize: Int) {
        self.wallId = wallId
        self.boulderId = boulderId
        self.pageSize = pageSize
    }

    func load(page: Int = 0, from service: (any ActivityLogService)?) async {
        guard let service else {
            failure = "Sign in to see this wall's activity."
            return
        }
        do {
            current = if let boulderId {
                try await service.boulder(wallId, boulderId: boulderId, page: page, pageSize: pageSize)
            } else {
                try await service.wall(wallId, page: page, pageSize: pageSize)
            }
            failure = nil
        } catch is CancellationError {
            return
        } catch APIError.status(404) {
            failure = "This instance does not show activity in the app yet."
        } catch {
            failure = WallListModel.message(for: error)
        }
    }
}
