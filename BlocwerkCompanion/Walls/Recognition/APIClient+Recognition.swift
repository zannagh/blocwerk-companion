import Foundation

/// Where a recognition is watched: a new wall's first photo, or a Wall Training photo.
enum RecognitionPlace: Equatable, Sendable {
    case wall(UUID)
    case training(UUID)

    var path: String {
        switch self {
        case .wall(let id): "/api/v1/walls/\(WallPaths.id(id))/standing/recognition"
        case .training(let id): "/api/v1/me/wall-training/projects/\(WallPaths.id(id))/recognition"
        }
    }
}

extension APIClient {
    /// Nil on 204: nothing is running.
    func recognition(_ place: RecognitionPlace, attempt: UUID?, since: Int?) async throws -> RecognitionAnswer? {
        var path = place.path
        if let attempt, let since {
            path += "?attempt=\(WallPaths.id(attempt))&since=\(since)"
        }
        let (data, http) = try await checkedResponse(path, method: "GET")
        guard http.statusCode != 204 else {
            return nil
        }
        return try DocumentDecoder.decode(RecognitionAnswer.self, from: data)
    }
}
