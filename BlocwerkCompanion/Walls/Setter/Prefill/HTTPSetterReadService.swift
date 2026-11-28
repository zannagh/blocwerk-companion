import Foundation

/// The two reads for a device key.
struct HTTPSetterReadService: SetterReadService {
    let client: APIClient

    func prefill(_ wallId: UUID, boulderId: UUID) async throws -> RevisePrefill {
        let data = try await client.send(
            "/api/v1/walls/\(WallPaths.id(wallId))/boulders/\(WallPaths.id(boulderId))/revise-prefill", method: "GET")
        return try DocumentDecoder.decode(RevisePrefill.self, from: data)
    }

    func meta(_ wallId: UUID) async throws -> [BoulderMeta] {
        let data = try await client.send("/api/v1/walls/\(WallPaths.id(wallId))/boulder-meta", method: "GET")
        return try DocumentDecoder.decode([BoulderMeta].self, from: data)
    }
}
