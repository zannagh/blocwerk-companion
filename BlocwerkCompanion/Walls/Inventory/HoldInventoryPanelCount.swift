import Foundation

/// How many holds of one inventory group are on one panel, by the panel's name for people ("Centre panel").
struct HoldInventoryPanelCount: Hashable, Sendable {
    let panel: String
    let count: Int
}
