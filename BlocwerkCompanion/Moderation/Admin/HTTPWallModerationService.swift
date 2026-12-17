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
        // Gone already is what was wanted.
        guard (200..<300).contains(http.statusCode) || http.statusCode == 404 else {
            throw RefusalMessage.read(from: data).map { APIError.rejected(message: $0) } ?? APIError.status(http.statusCode)
        }
    }

    static func wallPath(_ wallId: UUID) -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))"
    }
}
