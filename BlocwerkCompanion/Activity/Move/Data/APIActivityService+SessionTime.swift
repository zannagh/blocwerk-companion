import Foundation

extension APIActivityService {
    func changeSessionTime(_ id: UUID, to request: SessionTimeRequest) async throws -> SessionTimeMove {
        try await client.worded("PUT", ActivityPaths.sessionTime(id), body: request)
    }
}

extension ActivityPaths {
    static func sessionTime(_ id: UUID) -> String {
        "\(sessions)/\(WallPaths.id(id))/time"
    }
}
