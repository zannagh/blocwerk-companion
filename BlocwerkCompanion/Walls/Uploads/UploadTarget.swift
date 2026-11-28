import Foundation

/// Where an upload goes: a wall's gallery (admins) or a boulder's beta clips (members).
enum UploadTarget: Codable, Hashable, Sendable {
    case wallPhoto(wallId: UUID)
    case betaVideo(wallId: UUID, boulderId: UUID)

    var wallId: UUID {
        switch self {
        case .wallPhoto(let wallId), .betaVideo(let wallId, _): wallId
        }
    }

    var isVideo: Bool {
        if case .betaVideo = self {
            return true
        }
        return false
    }

    /// The route, without the replay key.
    var path: String {
        switch self {
        case .wallPhoto(let wallId):
            "/api/v1/walls/\(WallPaths.id(wallId))/gallery"
        case .betaVideo(let wallId, let boulderId):
            "/api/v1/walls/\(WallPaths.id(wallId))/boulders/\(WallPaths.id(boulderId))/beta-videos"
        }
    }
}
