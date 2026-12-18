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
    /// When what is shown was saved, if the instance could not be reached; nil for a fresh read.
    private(set) var savedAt: Date?
    var sort = HoldInventorySort.mostFirst
    /// The manufacturer shown; empty for all.
    var manufacturer = ""

    init(wallId: UUID) {
        self.wallId = wallId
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
            // A reload that fails keeps what is shown: the page stays readable without a connection.
            if !isLoaded {
                state = .failed(WallListModel.message(for: error))
            }
        }
    }

    func show(_ data: WallData) {
        let inventory = HoldInventory(holds: data.holds, panels: data.wall.panels)
        wall = data.wall
        cursor = data.cursor
        savedAt = data.savedAt
        // A manufacturer the new read no longer lists would show an empty page with nothing to choose.
        if !inventory.manufacturers.contains(where: { HoldInventoryOrder.sameIgnoringCase($0, manufacturer) }) {
            manufacturer = ""
        }
        state = .loaded(inventory)
    }
}
