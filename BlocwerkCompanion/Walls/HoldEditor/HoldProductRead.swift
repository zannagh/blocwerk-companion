import Foundation

/// What was read for a hold's product id; `product` is nil when it could not be read.
struct HoldProductRead: Equatable, Sendable {
    /// The id asked for. A merged product answers with another one.
    let id: UUID
    let product: HoldProduct?
    /// False for a product taken from the shared catalogue, until the wall's version of it is read.
    private(set) var isOfWall = true
    private(set) var failed = false

    static func picked(_ product: HoldProduct) -> HoldProductRead {
        var read = HoldProductRead(product)
        read.isOfWall = false
        return read
    }

    /// The same product as the wall shows it; `failed` when that cannot be read.
    func readingWall(from source: HoldProductSource) async -> HoldProductRead {
        var next = self
        guard let own = try? await source.product(id) else {
            next.failed = true
            return next
        }
        next = HoldProductRead(id: id, product: own)
        return next
    }

    var placement: HoldPlaceAsk {
        guard let product else {
            return .none
        }
        if isOfWall {
            return product.changedForWall == nil ? .none : .ready(product)
        }
        // An older instance's product says nothing of sets and mountings: nothing to wait for.
        let knows = product.changedForWall != nil || product.set != nil || product.mounts != nil
        return !knows ? .none : failed ? .failed : .waiting
    }

    init(_ product: HoldProduct) {
        id = product.id
        self.product = product
    }

    private init(id: UUID, product: HoldProduct?) {
        self.id = id
        self.product = product
    }

    /// Nil when the read was called off.
    static func of(_ id: UUID, from source: HoldProductSource?) async -> HoldProductRead? {
        let product = try? await source?.product(id)
        return Task.isCancelled ? nil : HoldProductRead(id: id, product: product)
    }
}
