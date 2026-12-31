import Foundation

/// A wall's hold inventory: its live holds grouped by the shared product they are, read from the holds document (and
/// the wall document's panels). A port of the web's `HoldInventory`, so the app and the web list the same groups in
/// the same order.
///
/// A hold kept unconfirmed from an earlier generation (`kept`) is left out, as the wall view leaves it out of its
/// hold count.
struct HoldInventory: Hashable, Sendable {
    /// The products, most holds first (then by manufacturer and name).
    let groups: [HoldInventoryGroup]
    /// The holds without a product, or nil when every hold has one.
    let unassigned: HoldInventoryUnassigned?
    /// The number of live holds, with and without a product.
    let holdCount: Int
    /// The manufacturers of the listed products, by name.
    let manufacturers: [String]

    var productCount: Int {
        groups.count
    }

    /// Whether the wall has no live holds at all.
    var isEmpty: Bool {
        holdCount == 0
    }

    init(holds: HoldsDocument?, panels: [WallDocumentPanel]?) {
        let live = holds?.holds.filter { !$0.kept } ?? []
        let products = Dictionary((holds?.products ?? []).map { ($0.id, $0) }) { first, _ in first }
        let namer = HoldInventoryPanels.namer(panels)
        // A hold naming a product the document does not list (it never should) counts as one without a product.
        let listed: (HoldsDocumentHold) -> Bool = { $0.product.map { products[$0] != nil } ?? false }
        let byProduct = Dictionary(grouping: live.filter(listed)) { $0.product }
        let without = live.filter { !listed($0) }
        unassigned = without.isEmpty
            ? nil
            : HoldInventoryUnassigned(count: without.count, panels: HoldInventoryPanels.count(without, namer: namer))
        // In the order the holds first name each product, which the sort below keeps among equals, as the web's does.
        var seen: Set<UUID> = []
        let order = live.compactMap(\.product).filter { products[$0] != nil && seen.insert($0).inserted }
        groups = Self.sorted(
            order.compactMap { id in
                guard let product = products[id], let holds = byProduct[id] else {
                    return nil
                }
                let members = Set(product.set?.map(\.id) ?? [])
                let numbered = holds.compactMap(\.setMember).filter { members.isEmpty || members.contains($0) }
                return HoldInventoryGroup(
                    product: product, count: holds.count, panels: HoldInventoryPanels.count(holds, namer: namer),
                    setHolds: Set(numbered), unnumbered: holds.count - numbered.count)
            },
            by: .mostFirst)
        holdCount = live.count
        manufacturers = Self.manufacturers(of: groups)
    }

    /// The groups to show: one manufacturer's or all (nil or empty), in the chosen order.
    func shown(manufacturer: String?, sort: HoldInventorySort) -> [HoldInventoryGroup] {
        guard let manufacturer, !manufacturer.isEmpty else {
            return Self.sorted(groups, by: sort)
        }
        let own = groups.filter { HoldInventoryOrder.sameIgnoringCase($0.product.manufacturer, manufacturer) }
        return Self.sorted(own, by: sort)
    }

    /// A stable sort: equal groups keep the order they came in.
    private static func sorted(_ groups: [HoldInventoryGroup], by sort: HoldInventorySort) -> [HoldInventoryGroup] {
        groups.enumerated().sorted { first, second in
            let order = compare(first.element, second.element, by: sort)
            return order != 0 ? order < 0 : first.offset < second.offset
        }
        .map(\.element)
    }

    private static func compare(_ first: HoldInventoryGroup, _ second: HoldInventoryGroup, by sort: HoldInventorySort) -> Int {
        let byName = HoldInventoryOrder.byName(first.product, second.product)
        switch sort {
        case .mostFirst:
            return first.count != second.count ? second.count - first.count : byName
        case .fewestFirst:
            return first.count != second.count ? first.count - second.count : byName
        case .name:
            return byName
        }
    }

    /// Each manufacturer once, whatever its case, in the spelling listed first, by name.
    private static func manufacturers(of groups: [HoldInventoryGroup]) -> [String] {
        var names: [String] = []
        for group in groups where !names.contains(where: { HoldInventoryOrder.sameIgnoringCase($0, group.product.manufacturer) }) {
            names.append(group.product.manufacturer)
        }
        return names.sorted { HoldInventoryOrder.ignoringCase($0, $1) < 0 }
    }
}
