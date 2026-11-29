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
    /// Boulders per hold, for the overview's usage heat.
    private(set) var usageCounts: [UUID: Int] = [:]
    private(set) var list = BoulderListResult(active: [], archived: [])
    private(set) var facets: [UUID: BoulderFacets] = [:]
    private(set) var browseCounts = BoulderBrowseCounts()
    /// `boulder-meta` by boulder; nil until the instance answered it.
    private(set) var meta: [UUID: BoulderMeta]?
    /// The signed-in reader, for "Created by me".
    var readerId: UUID? {
        didSet { applyFilter() }
    }
    var filter = BoulderFilter() {
        didSet { applyFilter() }
    }
    /// The boulder browser's level; a list level narrows the list to its card.
    var browse = BoulderBrowse.landing {
        didSet {
            if case .list(let scope) = browse {
                filter.scope = scope
            }
        }
    }

    init(wallId: UUID) {
        self.wallId = wallId
        if let browse = DebugLaunch.browse {
            self.browse = browse
            if case .list(let scope) = browse {
                filter.scope = scope
            }
        }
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
            if let data, !self.facts.linkPairs.isEmpty {
                usageCounts = WallUsageHeat.counts(data.visibleBoulders, holds: data.holds, pairs: self.facts.linkPairs)
            }
            meta = await BoulderMetas.refresh(wallId, in: source)
            applyFilter()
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
        usageCounts = WallUsageHeat.counts(wall.visibleBoulders, holds: wall.holds)
        facets = BoulderFacetIndex.facets(wall.visibleBoulders, families: families, holds: wall.holds)
        let active = Set(wall.visibleBoulders.filter { !$0.isArchived }.map(\.id))
        browseCounts = BoulderBrowseCounts(
            families: families.filter { active.contains($0.key) },
            facets: facets, mine: wall.mine, hasMarks: wall.hasMarks)
        applyFilter()
        state = .loaded
    }

    private func applyFilter() {
        guard let data else {
            return
        }
        list = BoulderList.apply(
            data.visibleBoulders, mine: data.mine, filter: filter, families: families, facets: facets,
            meta: BoulderMetaFilter(entries: meta ?? [:], readerId: readerId))
    }
}
