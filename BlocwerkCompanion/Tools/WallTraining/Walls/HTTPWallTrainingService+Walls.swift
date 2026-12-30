import Foundation

/// The wall's routes (`/api/v1/walls/{id}/training`).
extension HTTPWallTrainingService: TrainingWallService {
    static func wallPath(_ wallId: UUID, _ rest: String = "") -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/training\(rest)"
    }

    func wall(_ wallId: UUID) async throws -> TrainingWall {
        try await decode(Self.wallPath(wallId), method: "GET")
    }

    func switchOn(_ wallId: UUID, textVersion: Int) async throws -> TrainingWall {
        try await decode(Self.wallPath(wallId), method: "PUT", body: try JSONEncoder().encode(["textVersion": textVersion]))
    }

    func switchOff(_ wallId: UUID) async throws {
        _ = try await send(Self.wallPath(wallId), method: "DELETE")
    }

    func offer(_ wallId: UUID) async throws -> TrainingWallOffer {
        try await decode(Self.wallPath(wallId, "/offer"), method: "GET")
    }

    func makePhotos(_ wallId: UUID, generation: Int) async throws -> TrainingWallMade {
        try await decode(Self.wallPath(wallId, "/photos"), method: "POST", body: try JSONEncoder().encode(["generation": generation]))
    }
}
