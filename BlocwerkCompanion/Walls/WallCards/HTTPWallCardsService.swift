import Foundation

/// The wall card reads for a device key (`GET /api/v1/walls/{w}/leaderboard|temperature|look-over`).
struct HTTPWallCardsService: WallCardsService {
    let client: APIClient

    func leaderboard(_ wallId: UUID) async throws -> [WallLeaderboardEntry] {
        try await read(wallId, "leaderboard")
    }

    func temperature(_ wallId: UUID, range: WallTemperatureRange) async throws -> WallTemperature {
        try await read(wallId, "temperature?range=\(range.rawValue)")
    }

    func lookOver(_ wallId: UUID) async throws -> WallLookOver {
        try await read(wallId, "look-over")
    }

    func finishLookOver(_ wallId: UUID) async throws -> WallLookOver? {
        try await client.finishLookOver(wallId, leaveOpen: false)
    }

    private func read<T: Decodable>(_ wallId: UUID, _ rest: String) async throws -> T {
        try DocumentDecoder.decode(T.self, from: try await client.send("/api/v1/walls/\(WallPaths.id(wallId))/\(rest)", method: "GET"))
    }
}
