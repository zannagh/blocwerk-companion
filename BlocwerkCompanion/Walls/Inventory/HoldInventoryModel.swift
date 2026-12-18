import Foundation
import Observation

/// A wall's hold inventory page: the wall's documents grouped once per read, then sorted and filtered.
@MainActor
@Observable
final class HoldInventoryModel {
    let wallId: UUID

    private(set) var state = ActivityLoadState<HoldInventory>.loading
    private(set) var wallName: String?
    var sort = HoldInventorySort.mostFirst
    /// The manufacturer shown; empty for all.
    var manufacturer = ""

    init(wallId: UUID) {
        self.wallId = wallId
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
            state = .failed(WallListModel.message(for: error))
        }
    }

    func show(_ data: WallData) {
        let inventory = HoldInventory(holds: data.holds, panels: data.wall.panels)
        wallName = data.wall.name
        // A manufacturer the new read no longer lists would show an empty page with nothing to choose.
        if !inventory.manufacturers.contains(where: { HoldInventoryOrder.sameIgnoringCase($0, manufacturer) }) {
            manufacturer = ""
        }
        state = .loaded(inventory)
    }
}
