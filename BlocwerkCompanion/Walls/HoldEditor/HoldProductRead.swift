import Foundation

/// What was read for a hold's product id; `product` is nil when it could not be read.
struct HoldProductRead: Equatable, Sendable {
    /// The id asked for. A merged product answers with another one.
    let id: UUID
    let product: HoldProduct?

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
