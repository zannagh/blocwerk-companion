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
    /// The linked hold pairs read last; a read that fails later leaves them. Nil until one worked.
    @ObservationIgnored private var linkPairs: [[UUID]]?
    /// Whether `usageCounts` says it for every hold: not without the boulders, and on several photos not before the links
    /// were read, as a hold in the overlap is on two of them and a boulder names one.
    private(set) var knowsUsage = false
    private(set) var list = BoulderListResult(active: [], archived: [])
    private(set) var facets: [UUID: BoulderFacets] = [:]
    private(set) var browseCounts = BoulderBrowseCounts()
    /// `boulder-meta` by boulder; nil until the instance answered it.
    private(set) var meta: [UUID: BoulderMeta]?
    /// The disputed grades, for the marks in the list.
    private(set) var disputes: [GradeDispute] = []
    /// The signed-in reader, for "Created by me" and the remembered filters.
    var readerId: UUID? {
        didSet {
            restoreFilter()
            applyFilter()
        }
    }
    var filter = BoulderFilter() {
        didSet {
            applyFilter()
            rememberFilter()
        }
    }
    /// Where the filters and sort are kept per wall and reader.
    var filterMemory = BoulderFilterMemory()
    /// The reader whose remembered filters were read; filters are only written for them.
    private var restoredFor: UUID?
    /// A short message for the page's toast (a restore done or refused).
    var notice: String?
    /// Archived boulders whose restore is on its way (a second tap waits for it).
    var restoring: Set<UUID> = []
    /// The boulder browser's level; a list level narrows the list to its card.
    var browse = BoulderBrowse.landing {
        didSet {
            if case .list(let scope) = browse {
                filter.scope = scope
            }
        }
    }

    /// The swipe back on the boulder list: up one browser level, as the web's back does. False on the landing or with
    /// another page of the wall showing, where the swipe leaves the wall.
    func stepUp(onBoulders: Bool) -> Bool {
        guard onBoulders, let up = browse.up else {
            return false
        }
        browse = up
        return true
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

    /// Holds kept unconfirmed from an earlier generation (the last update did not find them), as the web counts them.
    var keptHoldCount: Int? {
        guard let data, let holds = data.holds else {
            return nil
        }
        return holds.holds.count { $0.kept && $0.generation <= data.wall.generation }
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
            take(await facts)
            meta = await BoulderMetas.refresh(wallId, in: source)
            applyFilter()
            disputes = await source.gradeDisputes(wallId)
        } catch is CancellationError {
            return
        } catch {
            state = .failed(WallListModel.message(for: error))
        }
    }

    /// Reads the member count and link facts again (after the link tool changed links or finalized them).
    func reloadFacts(from source: (any WallDataSource)?) async {
        guard let source else {
            return
        }
        take(await source.facts(wallId))
    }

    /// Another account reads the wall: what the one before may do here is not theirs.
    func forgetFacts() {
        facts = .unknown
        linkPairs = nil
        countUsage()
    }

    /// A read that failed says nothing: the facts read last stay, as the pages for running the wall follow them.
    private func take(_ read: WallFacts) {
        guard read != .unknown else {
            return
        }
        facts = read
        linkPairs = read.linkPairs ?? linkPairs
        countUsage()
    }

    private func countUsage() {
        guard let data else {
            return
        }
        usageCounts = WallUsageHeat.counts(data.visibleBoulders, holds: data.holds, pairs: linkPairs ?? [])
        knowsUsage = data.boulders != nil && (linkPairs != nil || (grid?.panels.count ?? 0) <= 1)
    }

    func show(_ wall: WallData) {
        data = wall
        grid = WallPanelGrid(wall: wall.wall, holds: wall.holds)
        families = BoulderFamilies.rows(wall.visibleBoulders)
        countUsage()
        let styles = wall.styleCatalog
        facets = BoulderFacetIndex.facets(
            wall.visibleBoulders, families: families, holds: wall.holds, styles: styles, holdTypes: wall.holdTypeCatalog)
        let active = Set(wall.visibleBoulders.filter { !$0.isArchived }.map(\.id))
        browseCounts = BoulderBrowseCounts(
            families: families.filter { active.contains($0.key) },
            facets: facets, mine: wall.mine, hasMarks: wall.hasMarks, styles: styles.offered(),
            holdTypes: wall.holdTypeOptions)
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

    /// Reads the reader's remembered filters for this wall once they are known (the search and the browser's card stay).
    private func restoreFilter() {
        guard let readerId, restoredFor != readerId else {
            return
        }
        restoredFor = readerId
        var restored = filter
        filterMemory.restore(into: &restored, wall: wallId, user: readerId)
        if restored != filter {
            filter = restored
        }
    }

    private func rememberFilter() {
        guard let readerId, restoredFor == readerId else {
            return
        }
        filterMemory.remember(filter, wall: wallId, user: readerId)
    }
}
