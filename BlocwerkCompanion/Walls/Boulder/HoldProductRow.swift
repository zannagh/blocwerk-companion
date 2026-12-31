import Foundation

/// One line of a boulder's hold products: the product and how many of the boulder's holds are it.
struct HoldProductRow: Equatable, Identifiable, Sendable {
    let product: HoldsDocumentProduct
    let count: Int
    /// Which holds of the product's set the boulder's holds are, where said.
    var setHolds: Set<UUID> = []

    var id: UUID {
        product.id
    }

    /// The buy link, only as an http or https address with a host. Space around it is dropped first, as the web does.
    var buyURL: URL? {
        guard let text = product.buyUrl?.trimmingCharacters(in: .whitespacesAndNewlines), let url = URL(string: text),
              let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https", url.host() != nil
        else {
            return nil
        }
        return url
    }

    /// The rows of a boulder's holds, as the web's `BoulderHoldProducts`: grouped by product with a count, by
    /// manufacturer and then name; a hold without a product, or naming one the document does not list, adds nothing.
    static func rows(holdIds: Set<UUID>, holds: HoldsDocument?) -> [HoldProductRow] {
        guard let holds, let products = holds.products, !products.isEmpty else {
            return []
        }
        var counts: [UUID: Int] = [:]
        var members: [UUID: Set<UUID>] = [:]
        for hold in holds.holds where holdIds.contains(hold.id) {
            if let product = hold.product {
                counts[product, default: 0] += 1
                if let member = hold.setMember {
                    members[product, default: []].insert(member)
                }
            }
        }
        let byId = Dictionary(products.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return counts.compactMap { id, count in byId[id].map { HoldProductRow(product: $0, count: count, setHolds: members[id] ?? []) } }
            .sorted { a, b in
                let manufacturer = a.product.manufacturer.localizedCaseInsensitiveCompare(b.product.manufacturer)
                if manufacturer != .orderedSame {
                    return manufacturer == .orderedAscending
                }
                let name = a.product.name.localizedCaseInsensitiveCompare(b.product.name)
                return name == .orderedSame ? a.id.uuidString < b.id.uuidString : name == .orderedAscending
            }
    }
}
