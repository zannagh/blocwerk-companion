import Foundation

/// A wall's own styles and hold types, for its admins. Every change answers the whole list.
protocol WallCatalogService: Sendable {
    /// Nil on an older server, or for a reader who is no admin.
    func catalog(_ kind: WallCatalogKind, wallId: UUID) async throws -> WallCatalog?
    func add(_ kind: WallCatalogKind, wallId: UUID, name: String) async throws -> WallCatalog
    func change(_ kind: WallCatalogKind, wallId: UUID, flag: Int, _ change: WallCatalogChange) async throws -> WallCatalog
}
