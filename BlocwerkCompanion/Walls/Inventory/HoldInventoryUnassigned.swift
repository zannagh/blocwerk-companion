import Foundation

/// The live holds of a `HoldInventory` that have no product yet.
struct HoldInventoryUnassigned: Hashable, Sendable {
    let count: Int
    /// How many on each panel; empty on a wall with fewer than two panels.
    let panels: [HoldInventoryPanelCount]
}
