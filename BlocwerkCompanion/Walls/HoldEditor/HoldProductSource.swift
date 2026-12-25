import Foundation

/// Where the editor reads and adds products: the instance, or a few from memory on the fixtures.
struct HoldProductSource: Sendable {
    let manufacturers: @Sendable () async throws -> [HoldManufacturer]
    let products: @Sendable (_ manufacturerId: UUID) async throws -> [HoldProduct]
    let product: @Sendable (UUID) async throws -> HoldProduct
    let add: @Sendable (NewHoldProduct) async throws -> HoldProduct

    static func instance(_ client: APIClient, wallId: UUID) -> HoldProductSource {
        HoldProductSource(
            manufacturers: { try await client.holdManufacturers() },
            products: { try await client.holdProducts(manufacturerId: $0) },
            product: { try await client.holdProduct($0) },
            add: { try await client.addHoldProduct(wallId, $0) })
    }
}
