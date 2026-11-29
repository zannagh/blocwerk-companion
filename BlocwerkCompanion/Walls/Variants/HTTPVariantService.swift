import Foundation

/// The variant links for a device key (`PUT /api/v1/walls/{w}/boulders/{b}/parent|variants`), with the boulder
/// actions' request and refusal handling.
struct HTTPVariantService: VariantService {
    let client: APIClient

    func setParent(_ wallId: UUID, boulderId: UUID, parentId: UUID?) async throws -> VariantLinks {
        let body = try JSONEncoder().encode(["parentId": parentId.map(WallPaths.id)])
        return try await put(wallId, boulderId, "parent", body: body)
    }

    func setVariants(_ wallId: UUID, boulderId: UUID, variantIds: [UUID]) async throws -> VariantLinks {
        let body = try JSONEncoder().encode(["variantIds": variantIds.map(WallPaths.id)])
        return try await put(wallId, boulderId, "variants", body: body)
    }

    private func put(_ wallId: UUID, _ boulderId: UUID, _ rest: String, body: Data) async throws -> VariantLinks {
        let path = "/api/v1/walls/\(WallPaths.id(wallId))/boulders/\(WallPaths.id(boulderId))/\(rest)"
        let data = try await HTTPBoulderActionService(client: client).sendRaw("PUT", path, body: body)
        return try DocumentDecoder.decode(VariantLinks.self, from: data)
    }
}
