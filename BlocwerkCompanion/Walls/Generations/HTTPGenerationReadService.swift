import Foundation

/// The two reads for a device key.
struct HTTPGenerationReadService: GenerationReadService {
    let client: APIClient

    func then(_ wallId: UUID, boulderId: UUID) async throws -> BoulderThen {
        let data = try await client.send(
            "/api/v1/walls/\(WallPaths.id(wallId))/boulders/\(WallPaths.id(boulderId))/then", method: "GET")
        return try DocumentDecoder.decode(BoulderThen.self, from: data)
    }

    func panels(_ wallId: UUID, generation: Int) async throws -> GenerationPanels {
        let data = try await client.send(
            "/api/v1/walls/\(WallPaths.id(wallId))/generations/\(generation)/panels", method: "GET")
        return try DocumentDecoder.decode(GenerationPanels.self, from: data)
    }
}
