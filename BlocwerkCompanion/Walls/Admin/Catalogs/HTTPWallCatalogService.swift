import Foundation

/// The catalog routes with the device key. A refusal's `{ message }` comes back as `APIError.rejected`.
struct HTTPWallCatalogService: WallCatalogService {
    let client: APIClient

    func catalog(_ kind: WallCatalogKind, wallId: UUID) async throws -> WallCatalog? {
        try await client.offered(Self.path(kind, wallId))
    }

    func add(_ kind: WallCatalogKind, wallId: UUID, name: String) async throws -> WallCatalog {
        try await client.worded("POST", Self.path(kind, wallId), body: ["name": name])
    }

    func change(_ kind: WallCatalogKind, wallId: UUID, flag: Int, _ change: WallCatalogChange) async throws -> WallCatalog {
        try await client.worded("PUT", Self.path(kind, wallId) + "/\(flag)", body: change)
    }

    static func path(_ kind: WallCatalogKind, _ wallId: UUID) -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/\(kind.path)"
    }
}
