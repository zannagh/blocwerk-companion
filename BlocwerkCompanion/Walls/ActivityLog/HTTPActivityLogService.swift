import Foundation

/// The activity reads for a device key (`GET /api/v1/walls/{w}/activity`, `…/boulders/{b}/activity`).
struct HTTPActivityLogService: ActivityLogService {
    let client: APIClient

    func wall(_ wallId: UUID, page: Int, pageSize: Int) async throws -> ActivityLogPage {
        try await read("/api/v1/walls/\(WallPaths.id(wallId))/activity?page=\(page)&pageSize=\(pageSize)")
    }

    func boulder(_ wallId: UUID, boulderId: UUID, page: Int, pageSize: Int) async throws -> ActivityLogPage {
        try await read(
            "/api/v1/walls/\(WallPaths.id(wallId))/boulders/\(WallPaths.id(boulderId))/activity?page=\(page)&pageSize=\(pageSize)")
    }

    private func read(_ path: String) async throws -> ActivityLogPage {
        try DocumentDecoder.decode(ActivityLogPage.self, from: try await client.send(path, method: "GET"))
    }
}
