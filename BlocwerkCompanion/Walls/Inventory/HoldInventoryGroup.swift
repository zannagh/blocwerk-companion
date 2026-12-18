import Foundation

/// One product of a `HoldInventory`: how many of the wall's live holds are it, and where.
struct HoldInventoryGroup: Hashable, Identifiable, Sendable {
    /// The product as the holds document lists it (no picture or link unless approved).
    let product: HoldsDocumentProduct
    let count: Int
    /// How many on each panel; empty on a wall with fewer than two panels.
    let panels: [HoldInventoryPanelCount]

    var id: UUID {
        product.id
    }

    /// The buy link, only as an http or https address.
    var buyURL: URL? {
        HoldProductRow(product: product, count: count).buyURL
    }
}
