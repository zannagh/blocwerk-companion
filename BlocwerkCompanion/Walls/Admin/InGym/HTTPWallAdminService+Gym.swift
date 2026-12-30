import Foundation

/// A wall in a gym: `POST /api/v1/gyms/{g}/walls`, and `GET` and `DELETE /api/v1/walls/{w}/gym` (contract 1.11.0).
extension HTTPWallAdminService {
    func createGymWall(_ request: GymWallCreateRequest, in gymId: UUID) async throws -> WallCreated {
        try await call("POST", GymPaths.walls(gymId), body: request)
    }

    /// 204: the wall is in no gym, or not one this reader may take it out of.
    func wallGym(_ wallId: UUID) async throws -> WallGym? {
        let data = try await send("GET", wall(wallId, "gym"))
        return data.isEmpty ? nil : try DocumentDecoder.decode(WallGym.self, from: data)
    }

    func takeOutOfGym(_ wallId: UUID) async throws {
        try await send("DELETE", wall(wallId, "gym"))
    }
}
