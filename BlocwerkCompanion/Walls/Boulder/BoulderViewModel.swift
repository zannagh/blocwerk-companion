import Foundation
import Observation

/// The boulder page's state: the wall it is on and what the page derives for the boulder.
@MainActor
@Observable
final class BoulderViewModel {
    enum State: Equatable {
        case loading
        case loaded
        case failed(String)
    }

    let wallId: UUID
    let boulderId: UUID
    private(set) var state = State.loading
    private(set) var data: WallData?
    private(set) var boulder: BouldersDocumentBoulder?
    private(set) var grid: WallPanelGrid?
    private(set) var holds: BoulderHolds?
    private(set) var start: WallPanel?
    /// Its comments, newest first.
    private(set) var comments: [CommentsDocumentComment] = []

    init(wallId: UUID, boulderId: UUID) {
        self.wallId = wallId
        self.boulderId = boulderId
    }

    func load(from source: (any WallDataSource)?) async {
        guard let source else {
            state = .failed("Set the address of your Blocwerk instance first.")
            return
        }
        do {
            show(try await source.wall(wallId))
        } catch is CancellationError {
            return
        } catch {
            state = .failed(WallListModel.message(for: error))
        }
    }

    func show(_ wall: WallData) {
        data = wall
        guard let found = wall.visibleBoulders.first(where: { $0.id == boulderId }) else {
            state = .failed("This boulder is not on the wall, or not for you to see.")
            return
        }
        let grid = WallPanelGrid(wall: wall.wall, holds: wall.holds)
        let holds = BoulderHolds(boulder: found, holds: wall.holds, grid: grid)
        boulder = found
        self.grid = grid
        self.holds = holds
        start = grid.start(for: holds.ids)
        comments = wall.comments(for: boulderId).reversed()
        state = .loaded
    }

    /// The rest of the boulder's published family: on a parent its variants, on a variant the parent and siblings.
    var family: [BouldersDocumentBoulder] {
        guard let boulder, let data else {
            return []
        }
        let parentId = boulder.parentBoulderId ?? boulder.id
        return data.visibleBoulders
            .filter {
                $0.id != boulder.id && !$0.isDraft && !$0.isArchived
                    && ($0.id == parentId || $0.parentBoulderId == parentId)
            }
            .sorted { lhs, rhs in
                if (lhs.id == parentId) != (rhs.id == parentId) {
                    return lhs.id == parentId
                }
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            }
    }

    var parentId: UUID? {
        boulder.map { $0.parentBoulderId ?? $0.id }
    }
}
