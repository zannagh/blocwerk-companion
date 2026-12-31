import Foundation

/// Where the editor reads and adds products: the instance, or a few from memory on the fixtures.
struct HoldProductSource: Sendable {
    let manufacturers: @Sendable () async throws -> [HoldManufacturer]
    let products: @Sendable (_ manufacturerId: UUID) async throws -> [HoldProduct]
    let product: @Sendable (UUID) async throws -> HoldProduct
    let add: @Sendable (NewHoldProduct) async throws -> HoldProduct
    /// The wall it reads for, whose own picture a product may have.
    var wallId: UUID? = nil

    static func instance(_ client: APIClient, wallId: UUID) -> HoldProductSource {
        HoldProductSource(
            manufacturers: { try await client.holdManufacturers() },
            products: { try await client.holdProducts(manufacturerId: $0) },
            product: { try await client.holdProduct($0, wallId: wallId) },
            add: { try await client.addHoldProduct(wallId, $0) }, wallId: wallId)
    }
}
