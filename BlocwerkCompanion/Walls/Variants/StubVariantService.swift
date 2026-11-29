import Foundation

/// The variant links over the fixtures: stored as sent.
struct StubVariantService: VariantService {
    func setParent(_ wallId: UUID, boulderId: UUID, parentId: UUID?) async throws -> VariantLinks {
        VariantLinks(boulderId: boulderId, parentId: parentId, variantIds: [])
    }

    func setVariants(_ wallId: UUID, boulderId: UUID, variantIds: [UUID]) async throws -> VariantLinks {
        VariantLinks(boulderId: boulderId, parentId: nil, variantIds: variantIds)
    }
}
