import Foundation
import Observation

/// A wall's hold inventory page: the wall's documents grouped once per read, then sorted and filtered.
@MainActor
@Observable
final class HoldInventoryModel {
    let wallId: UUID

    private(set) var state = ActivityLoadState<HoldInventory>.loading
    /// The wall document of the last read: its name, and whether update mode hides the wall.
    private(set) var wall: WallDocument?
    /// The docs index's cursor of the last read, for following the wall's feed.
    private(set) var cursor: String?
    /// When what is shown was read, if it is not fresh: what this iPhone saved while the instance could not be
    /// reached, or the last good read when a reload failed. Nil for a fresh read.
    private(set) var savedAt: Date?
    /// When what is shown was read.
    private var readAt: Date?
    private let now: () -> Date
    var sort = HoldInventorySort.mostFirst
    /// The manufacturer shown; empty for all.
    var manufacturer = ""

    init(wallId: UUID, now: @escaping () -> Date = Date.init) {
        self.wallId = wallId
        self.now = now
    }

    var wallName: String? {
        wall?.name
    }

    var isLoaded: Bool {
        wall != nil
    }

    /// The holds without a product, shown only when no manufacturer is chosen (they have none).
    var shownUnassigned: HoldInventoryUnassigned? {
        guard case .loaded(let inventory) = state, manufacturer.isEmpty else {
            return nil
        }
        return inventory.unassigned
    }

    /// The groups to show, in the chosen order.
    var shown: [HoldInventoryGroup] {
        guard case .loaded(let inventory) = state else {
            return []
        }
        return inventory.shown(manufacturer: manufacturer, sort: sort)
    }

    func load(from source: (any WallDataSource)?) async {
        guard let source else {
            state = .failed("Sign in to see this wall's holds.")
            return
        }
        do {
            show(try await source.wall(wallId))
        } catch is CancellationError {
            return
        } catch let error as URLError where error.code == .cancelled {
            return
        } catch {
            // A reload that fails keeps what is shown, and says how old it is: it would look fresh otherwise.
            if isLoaded {
                savedAt = readAt
            } else {
                state = .failed(WallListModel.message(for: error))
            }
        }
    }

    func show(_ data: WallData) {
        let inventory = HoldInventory(holds: data.holds, panels: data.wall.panels)
        wall = data.wall
        cursor = data.cursor
        savedAt = data.savedAt
        readAt = data.savedAt ?? now()
        // The picker is shown only with several manufacturers. A filter whose manufacturer is gone, or that is left
        // with no picker to undo it, would hide rows (the holds without a product too) with nothing to choose.
        let offered = inventory.manufacturers.count > 1
            && inventory.manufacturers.contains { HoldInventoryOrder.sameIgnoringCase($0, manufacturer) }
        if !offered {
            manufacturer = ""
        }
        state = .loaded(inventory)
    }
}
