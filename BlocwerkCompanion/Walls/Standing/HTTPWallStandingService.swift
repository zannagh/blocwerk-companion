import Foundation

/// The standing routes with the device key. A refusal's `{ message }` comes back as `APIError.rejected`.
struct HTTPWallStandingService: WallStandingService {
    let client: APIClient

    func standing(wallId: UUID) async throws -> WallPageStanding? {
        try await client.offered(Self.path(wallId))
    }

    func retryPhoto(wallId: UUID) async throws {
        try await client.wordedAction("POST", Self.path(wallId) + "/retry-photo")
    }

    static func path(_ wallId: UUID) -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/standing"
    }
}
