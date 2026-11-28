import Foundation
import Observation

/// The boulder page's state: the wall it is on and what the page derives for the boulder.
@MainActor
@Observable
final class BoulderViewModel {
    let wallId: UUID
    let boulderId: UUID
    private(set) var state = BoulderViewState.loading
    private(set) var data: WallData?
    private(set) var boulder: BouldersDocumentBoulder?
    private(set) var grid: WallPanelGrid?
    private(set) var holds: BoulderHolds?
    private(set) var start: WallPanel?
    /// Its comments, newest first.
    private(set) var comments: [CommentsDocumentComment] = []
    /// The reader's own goes on it, newest first (empty where the source cannot list them).
    private(set) var attempts: [AttemptRecord] = []
    /// Everyone's goes on it, newest first; nil where the instance does not list them.
    private(set) var log: [BoulderLogEntry]?

    init(wallId: UUID, boulderId: UUID) {
        self.wallId = wallId
        self.boulderId = boulderId
    }

    func load(from source: (any WallDataSource)?) async {
        guard let source else {
            state = .failed("Sign in to see your walls.")
            return
        }
        async let mine = myAttempts(from: source)
        async let everyone = (source as? any BoulderLogSource)?.boulderLog(wallId: wallId, boulderId: boulderId)
        do {
            show(try await source.wall(wallId))
            attempts = await mine
            log = await everyone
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

    private func myAttempts(from source: any WallDataSource) async -> [AttemptRecord] {
        guard let history = source as? any MyAttemptsSource,
              let all = try? await history.myAttempts(wallId: wallId)
        else {
            return attempts
        }
        return all.filter { $0.boulderId == boulderId }.sorted { $0.timestamp > $1.timestamp }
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
