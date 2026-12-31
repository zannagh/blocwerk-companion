import Foundation

/// The shared hold products (blocwerk 1.17.0). A refusal keeps its words.
extension APIClient {
    static let holdProductsPath = "/api/v1/hold-products"

    func holdManufacturers() async throws -> [HoldManufacturer] {
        try await worded("GET", "\(Self.holdProductsPath)/manufacturers")
    }

    func holdProducts(manufacturerId: UUID) async throws -> [HoldProduct] {
        try await worded("GET", "\(Self.holdProductsPath)?manufacturerId=\(WallPaths.id(manufacturerId))")
    }

    /// The id of a merged product answers with the one it became.
    func holdProduct(_ id: UUID) async throws -> HoldProduct {
        try await worded("GET", "\(Self.holdProductsPath)/\(WallPaths.id(id))")
    }

    /// The product as the wall shows it; an instance older than 1.25.0 has no such route and answers as shared.
    func holdProduct(_ id: UUID, wallId: UUID) async throws -> HoldProduct {
        do {
            return try await worded("GET", WallPaths.wallHoldProduct(id, wallId: wallId))
        } catch APIError.status(404) {
            return try await holdProduct(id)
        }
    }

    /// The product of these names, made when there is none, so sending it again is harmless.
    func addHoldProduct(_ wallId: UUID, _ product: NewHoldProduct) async throws -> HoldProduct {
        try await worded("POST", "/api/v1/walls/\(WallPaths.id(wallId))/hold-products", body: product)
    }
}
