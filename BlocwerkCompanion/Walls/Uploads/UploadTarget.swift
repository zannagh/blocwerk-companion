import Foundation

/// Where an upload goes: a wall's gallery (admins) or a boulder's beta clips (members, or who takes part in a gym).
enum UploadTarget: Codable, Hashable, Sendable {
    case wallPhoto(wallId: UUID)
    case betaVideo(wallId: UUID, boulderId: UUID)
    /// A clip of a boulder in a gym's section.
    case sectionVideo(gymId: UUID, sectionId: UUID, boulderId: UUID)

    var wallId: UUID {
        switch self {
        case .wallPhoto(let wallId), .betaVideo(let wallId, _): wallId
        case .sectionVideo(_, let sectionId, _): sectionId
        }
    }

    var isVideo: Bool {
        boulderId != nil
    }

    var isInGym: Bool {
        if case .sectionVideo = self {
            return true
        }
        return false
    }

    /// The boulder a clip is of; nil for a wall's photo.
    var boulderId: UUID? {
        switch self {
        case .wallPhoto: nil
        case .betaVideo(_, let boulderId), .sectionVideo(_, _, let boulderId): boulderId
        }
    }

    /// The route, without the replay key.
    var path: String {
        switch self {
        case .wallPhoto(let wallId):
            "/api/v1/walls/\(WallPaths.id(wallId))/gallery"
        case .betaVideo(let wallId, let boulderId):
            "\(BoulderPlace.wall(wallId).path(of: boulderId))/beta-videos"
        case .sectionVideo(let gymId, let sectionId, let boulderId):
            "\(BoulderPlace.section(gymId: gymId, sectionId: sectionId).path(of: boulderId))/beta-videos"
        }
    }
}
