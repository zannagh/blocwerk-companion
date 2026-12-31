import Foundation
import Synchronization

/// A few products in memory, for the fixtures' editor; what is added stays until the app ends.
final class HoldProductShelf: Sendable {
    static let sample = HoldProductShelf()

    private let products = Mutex([
        HoldProductShelf.setOfThree(HoldProductShelf.product(1, maker: 1, "EuroHolds", "Big Jug")),
        HoldProductShelf.product(2, maker: 1, "EuroHolds", "Crimp Set 2"),
        HoldProductShelf.product(3, maker: 1, "EuroHolds", "Volume No. 7", approval: .waiting),
        HoldProductShelf.product(4, maker: 2, "Gr\u{FC}ngriff", "Sloper XL"),
    ])

    var source: HoldProductSource {
        HoldProductSource(
            manufacturers: {
                let makers = self.all.map { HoldManufacturer(id: $0.manufacturerId, name: $0.manufacturer) }
                return Dictionary(makers.map { ($0.id, $0) }) { first, _ in first }.values.sorted { $0.name < $1.name }
            },
            products: { id in self.all.filter { $0.manufacturerId == id }.sorted { $0.name < $1.name } },
            product: { id in
                guard let product = self.all.first(where: { $0.id == id }) else {
                    throw APIError.status(404)
                }
                return product
            },
            add: { self.add($0) })
    }

    private var all: [HoldProduct] {
        products.withLock { $0 }
    }

    private func add(_ new: NewHoldProduct) -> HoldProduct {
        products.withLock { products in
            let maker = products.first { HoldProductMatch.isSame($0.manufacturer, new.manufacturer) }
            if let known = products.first(where: {
                $0.manufacturerId == maker?.manufacturerId && HoldProductMatch.isSame($0.name, new.name)
            }) {
                return known
            }
            let added = HoldProduct(
                id: UUID(), manufacturerId: maker?.manufacturerId ?? UUID(), manufacturer: maker?.manufacturer ?? new.manufacturer,
                name: new.name, buyUrl: nil, imageSha: nil, approval: .waiting)
            products.append(added)
            return added
        }
    }

    private static func product(
        _ number: Int, maker: Int, _ manufacturer: String, _ name: String, approval: HoldProductApproval = .approved
    ) -> HoldProduct {
        HoldProduct(
            id: sampleId("9a", number), manufacturerId: sampleId("9b", maker), manufacturer: manufacturer, name: name,
            buyUrl: nil, imageSha: nil, approval: approval)
    }

    /// Sold as a set of three, with a price in two regions and a picture of the wall's own words.
    private static func setOfThree(_ product: HoldProduct) -> HoldProduct {
        var product = product
        product.set = (1...3).map { HoldProductSetHold(id: sampleId("9c", $0), name: "\($0)/3") }
        product.prices = [
            HoldProductPrice(region: "Eu", amount: 89, currency: "EUR"),
            HoldProductPrice(region: "Switzerland", amount: 94, currency: "CHF"),
        ]
        product.changedForWall = true
        return product
    }

    private static func sampleId(_ prefix: String, _ number: Int) -> UUID {
        UUID(uuidString: String(format: "\(prefix)000000-0000-4000-8000-%012d", number)) ?? UUID()
    }
}
