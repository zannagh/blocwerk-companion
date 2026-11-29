import Foundation

/// The "Mark Variant" page's two modes.
protocol VariantService: Sendable {
    func setParent(_ wallId: UUID, boulderId: UUID, parentId: UUID?) async throws -> VariantLinks
    func setVariants(_ wallId: UUID, boulderId: UUID, variantIds: [UUID]) async throws -> VariantLinks
}
