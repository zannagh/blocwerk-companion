import Foundation

/// The activity reads for a device key (`GET /api/v1/walls/{w}/activity`, `…/boulders/{b}/activity`).
struct HTTPActivityLogService: ActivityLogService {
    let client: APIClient
    /// Keeps a boulder's newest rows for offline, so the reader still sees their goes.
    var store: ShaFileStore?

    func wall(_ wallId: UUID, page: Int, pageSize: Int) async throws -> ActivityLogPage {
        try await read("/api/v1/walls/\(WallPaths.id(wallId))/activity?page=\(page)&pageSize=\(pageSize)")
    }

    func boulder(_ wallId: UUID, boulderId: UUID, page: Int, pageSize: Int) async throws -> ActivityLogPage {
        let path = "/api/v1/walls/\(WallPaths.id(wallId))/boulders/\(WallPaths.id(boulderId))/activity?page=\(page)&pageSize=\(pageSize)"
        guard let store, page == 0 else {
            return try await read(path)
        }
        let key = "activity-\(WallPaths.id(boulderId)).json"
        do {
            let data = try await client.send(path, method: "GET")
            let newest = try DocumentDecoder.decode(ActivityLogPage.self, from: data)
            store.save(data, for: key)
            return newest
        } catch let error as URLError where error.code != .cancelled {
            guard let saved = store.data(for: key) else {
                throw error
            }
            var page = try DocumentDecoder.decode(ActivityLogPage.self, from: saved)
            page.isSaved = true
            return page
        }
    }

    private func read(_ path: String) async throws -> ActivityLogPage {
        try DocumentDecoder.decode(ActivityLogPage.self, from: try await client.send(path, method: "GET"))
    }
}
