import Foundation
import Synchronization
@testable import Blocwerk

/// Products for the tests, and a source that notes what it is asked and can be made to fail.
final class HoldProductSamples: Sendable {
    static let maker = UUID(uuidString: "7D000000-0000-4000-8000-000000000001")!
    static let jug = product(1, "Big Jug")
    static let crimp = product(2, "Crimp Set 2")

    let asked = Mutex<[String]>([])
    /// What a picker took.
    let taken = Mutex<[HoldProduct]>([])
    let failure = Mutex<APIError?>(nil)

    static func product(_ number: Int, _ name: String, approval: HoldProductApproval = .approved) -> HoldProduct {
        HoldProduct(
            id: UUID(uuidString: "7E000000-0000-4000-8000-00000000000\(number)")!, manufacturerId: maker,
            manufacturer: "EuroHolds", name: name, buyUrl: nil, imageSha: nil, approval: approval)
    }

    var source: HoldProductSource {
        HoldProductSource(
            manufacturers: {
                try self.note("manufacturers")
                return [HoldManufacturer(id: Self.maker, name: "EuroHolds")]
            },
            products: { _ in
                try self.note("products")
                return [Self.jug, Self.crimp]
            },
            product: { id in
                try self.note("product")
                guard let product = [Self.jug, Self.crimp].first(where: { $0.id == id }) else {
                    throw APIError.status(404)
                }
                return product
            },
            add: { new in
                try self.note("add \(new.manufacturer)/\(new.name)")
                return Self.product(3, new.name, approval: .waiting)
            })
    }

    private func note(_ what: String) throws {
        asked.withLock { $0.append(what) }
        if let failure = failure.withLock({ $0 }) {
            throw failure
        }
    }
}
