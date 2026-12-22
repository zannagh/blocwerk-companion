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
    /// Told when a boulder's newest rows came from the instance itself: it need not show those logs any more.
    @ObservationIgnored weak var queue: MarkQueue?
    /// The page asked for last; an answer for an earlier ask is dropped.
    @ObservationIgnored private var wanted = 0
    @ObservationIgnored private var asked = 0

    init(wallId: UUID, boulderId: UUID? = nil, pageSize: Int) {
        self.wallId = wallId
        self.boulderId = boulderId
        self.pageSize = pageSize
    }

    /// Reads the open page again, or the last one left when a delete emptied it.
    func refresh(from service: (any ActivityLogService)?) async {
        await load(page: wanted, from: service)
        if let page = current, page.page > 0, page.items.isEmpty, page.page == wanted {
            await load(page: max(0, (page.totalCount - 1) / page.pageSize), from: service)
        }
    }

    func load(page: Int = 0, from service: (any ActivityLogService)?) async {
        guard let service else {
            failure = "Sign in to see this wall's activity."
            return
        }
        wanted = page
        asked += 1
        let ask = asked
        let started = Date.now
        do {
            let read = if let boulderId {
                try await service.boulder(wallId, boulderId: boulderId, page: page, pageSize: pageSize)
            } else {
                try await service.wall(wallId, page: page, pageSize: pageSize)
            }
            if ask == asked {
                current = read
                // A new log is on the first page only, and not in rows this iPhone saved.
                if let boulderId, read.page == 0, !read.isSaved {
                    queue?.listed(boulderId, readStartedAt: started)
                }
                failure = nil
            }
        } catch {
            guard ask == asked else {
                return
            }
            wanted = current?.page ?? 0
            show(error)
        }
    }

    private func show(_ error: any Error) {
        switch error {
        case is CancellationError:
            return
        case APIError.status(404):
            failure = "This instance does not show activity in the app yet."
        default:
            failure = WallListModel.message(for: error)
        }
    }
}
