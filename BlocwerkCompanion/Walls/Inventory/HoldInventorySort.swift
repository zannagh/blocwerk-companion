import Foundation

/// The order of a `HoldInventory`'s products.
enum HoldInventorySort: String, CaseIterable, Identifiable, Sendable {
    case mostFirst
    case fewestFirst
    /// By manufacturer, then product name.
    case name

    var id: Self { self }

    var title: String {
        switch self {
        case .mostFirst: "Most holds first"
        case .fewestFirst: "Fewest holds first"
        case .name: "By name"
        }
    }
}
