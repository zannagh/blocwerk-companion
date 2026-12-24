import Foundation

/// The routes of the "public wall" setting with the device key. A refusal's `{ message }` comes back as
/// `APIError.rejected`.
struct HTTPPublicWallService: PublicWallService {
    let client: APIClient

    func setting(wallId: UUID) async throws -> PublicWallSetting? {
        do {
            return try await client.worded("GET", Self.path(wallId))
        } catch APIError.status(404) {
            return nil
        }
    }

    func change(wallId: UUID, _ change: PublicWallChange) async throws -> PublicWallSetting {
        try await client.worded("PUT", Self.path(wallId), body: change)
    }

    func showLeaderboard(wallId: UUID, _ shown: Bool) async throws -> PublicWallSetting {
        try await client.worded("PUT", "\(Self.path(wallId))/leaderboard", body: ["shown": shown])
    }

    static func path(_ wallId: UUID) -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/public"
    }
}
