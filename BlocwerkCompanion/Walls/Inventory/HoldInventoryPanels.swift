import Foundation

/// Where an inventory group's holds are: how many on each panel, named by its grid position (the web's
/// `HoldInventoryPanels`).
enum HoldInventoryPanels {
    /// The name for holds that are on no panel's photo (a virtual hold on a wall of panels).
    static let offThePhotos = "Not on a photo"

    /// The panel name of a hold's panel id, or nil when a wall has fewer than two panels (one photo needs no "where").
    static func namer(_ panels: [WallDocumentPanel]?) -> ((UUID?) -> String)? {
        guard let panels, panels.count > 1 else {
            return nil
        }
        let names = Dictionary(panels.map { ($0.id, PanelCell(col: $0.col, row: $0.row).name) }) { first, _ in first }
        return { id in id.flatMap { names[$0] } ?? offThePhotos }
    }

    /// How many of `holds` are on each panel, most first and then by name; none without a namer.
    static func count(_ holds: [HoldsDocumentHold], namer: ((UUID?) -> String)?) -> [HoldInventoryPanelCount] {
        guard let namer else {
            return []
        }
        var counts: [String: Int] = [:]
        for hold in holds {
            counts[namer(hold.panelId), default: 0] += 1
        }
        return counts.map { HoldInventoryPanelCount(panel: $0.key, count: $0.value) }
            .sorted { first, second in
                first.count != second.count
                    ? first.count > second.count
                    : HoldInventoryOrder.ordinal(first.panel, second.panel) < 0
            }
    }
}
