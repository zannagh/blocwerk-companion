import Foundation
import Observation

/// The wall view's state: the loaded wall and what the page derives from it (the panel grid, the counts, the
/// families) and the filtered list, which follows the filter.
@MainActor
@Observable
final class WallViewModel {
    let wallId: UUID
    private(set) var state = WallViewState.loading
    private(set) var data: WallData?
    private(set) var facts = WallFacts.unknown
    private(set) var grid: WallPanelGrid?
    private(set) var families: [UUID: BoulderFamily] = [:]
    private(set) var list = BoulderListResult(active: [], archived: [])
    var filter = BoulderFilter() {
        didSet { applyFilter() }
    }

    init(wallId: UUID) {
        self.wallId = wallId
    }

    /// The live holds, without those kept unconfirmed from an earlier generation.
    var holdCount: Int? {
        data?.holds.map { $0.holds.count { !$0.kept } }
    }

    var boulderCount: Int? {
        data?.boulders.map { BoulderList.activeCount($0.boulders) }
    }

    func load(from source: (any WallDataSource)?) async {
        guard let source else {
            state = .failed("Sign in to see your walls.")
            return
        }
        async let facts = source.facts(wallId)
        do {
            show(try await source.wall(wallId))
            self.facts = await facts
        } catch is CancellationError {
            return
        } catch {
            state = .failed(WallListModel.message(for: error))
        }
    }

    func show(_ wall: WallData) {
        data = wall
        grid = WallPanelGrid(wall: wall.wall, holds: wall.holds)
        families = BoulderFamilies.rows(wall.visibleBoulders)
        applyFilter()
        state = .loaded
    }

    private func applyFilter() {
        guard let data else {
            return
        }
        list = BoulderList.apply(data.visibleBoulders, mine: data.mine, filter: filter, families: families)
    }
}
