import Foundation

/// The wall moderation routes with the device key. A refusal's `{ message }` comes back as `APIError.rejected`.
struct HTTPWallModerationService: WallModerationService {
    let client: APIClient

    func reports(wallId: UUID, openOnly: Bool) async throws -> [WallReport] {
        try await client.worded("GET", "\(Self.wallPath(wallId))/reports?status=\(openOnly ? "open" : "all")")
    }

    func dismiss(wallId: UUID, reportId: UUID) async throws -> WallReport {
        try await client.worded("POST", "\(Self.wallPath(wallId))/reports/\(WallPaths.id(reportId))/dismiss")
    }

    func remove(wallId: UUID, reportId: UUID) async throws -> WallReport {
        try await client.worded("POST", "\(Self.wallPath(wallId))/reports/\(WallPaths.id(reportId))/remove")
    }

    func deleteComment(wallId: UUID, commentId: UUID) async throws {
        let (data, http) = try await client.response("\(Self.wallPath(wallId))/comments/\(WallPaths.id(commentId))", method: "DELETE")
        if http.statusCode == 401 {
            await client.onUnauthorized()
            throw APIError.unauthorized
        }
        // Not 404: the route also answers it to a caller who is no longer on the wall, so it is never taken as done.
        guard (200..<300).contains(http.statusCode) else {
            throw RefusalMessage.read(from: data).map { APIError.rejected(message: $0) } ?? APIError.status(http.statusCode)
        }
    }

    static func wallPath(_ wallId: UUID) -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))"
    }
}
