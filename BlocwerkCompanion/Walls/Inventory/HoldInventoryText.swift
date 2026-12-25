import Foundation

/// The inventory's words, as the web's list says them.
enum HoldInventoryText {
    static let empty = "This wall has no holds yet."
    static let noProduct = "No product yet"
    /// The inventory is read-only and cannot tell whether the instance lets the app set products, so both places are named.
    static let whereToSet = "Products are set in the hold editor, or on the web."

    /// "1 hold", "12 holds".
    static func holds(_ count: Int) -> String {
        counted(count, "hold")
    }

    /// "12 holds · 3 products · 2 manufacturers".
    static func totals(_ inventory: HoldInventory) -> String {
        [holds(inventory.holdCount), counted(inventory.productCount, "product"),
         counted(inventory.manufacturers.count, "manufacturer")]
            .joined(separator: " · ")
    }

    /// "Centre panel 4 · Right panel 2"; nil on a wall of one photo, which needs no "where".
    static func panels(_ panels: [HoldInventoryPanelCount]) -> String? {
        panels.isEmpty ? nil : panels.map { "\($0.panel) \($0.count)" }.joined(separator: " · ")
    }

    /// What VoiceOver reads for a product: its name, how many holds and where.
    static func label(_ group: HoldInventoryGroup) -> String {
        let name = "\(group.product.manufacturer) \(group.product.name), \(holds(group.count))"
        return panels(group.panels).map { "\(name), \($0)" } ?? name
    }

    static func label(_ unassigned: HoldInventoryUnassigned) -> String {
        let name = "\(noProduct), \(holds(unassigned.count))"
        return panels(unassigned.panels).map { "\(name), \($0)" } ?? name
    }

    private static func counted(_ count: Int, _ noun: String) -> String {
        count == 1 ? "1 \(noun)" : "\(count) \(noun)s"
    }
}
