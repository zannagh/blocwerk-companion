import Foundation

/// The wall border's routes. A refused save keeps the instance's words.
extension APIClient {
    static func wallBorderPath(_ wallId: UUID) -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/border"
    }

    func wallBorder(_ wallId: UUID) async throws -> WallBorder {
        try await getDocument(Self.wallBorderPath(wallId))
    }

    /// No points removes the border.
    func saveWallBorder(_ wallId: UUID, points: [DocumentPoint]) async throws -> WallBorder {
        try await worded("PUT", Self.wallBorderPath(wallId), body: WallBorderRequest(points: points))
    }
}
