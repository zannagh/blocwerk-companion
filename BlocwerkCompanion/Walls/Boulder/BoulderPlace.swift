import Foundation

/// Where a boulder is: on a wall, or in a section of a gym. Inside the server a section is a wall too.
enum BoulderPlace: Hashable, Sendable {
    case wall(UUID)
    case section(gymId: UUID, sectionId: UUID)

    /// What queued writes and uploads carry.
    var wallId: UUID {
        switch self {
        case .wall(let wallId): wallId
        case .section(_, let sectionId): sectionId
        }
    }

    /// The wall a report names; a report on something in a gym names none.
    var reportWallId: UUID? {
        isInGym ? nil : wallId
    }

    var isInGym: Bool {
        if case .section = self {
            return true
        }
        return false
    }

    /// The boulder's route, without a trailing slash.
    func path(of boulderId: UUID) -> String {
        switch self {
        case .wall(let wallId): "/api/v1/walls/\(WallPaths.id(wallId))/boulders/\(WallPaths.id(boulderId))"
        case .section(let gymId, _): GymPaths.boulder(boulderId, in: gymId)
        }
    }

    /// Where a clip of this boulder is uploaded.
    func clipTarget(of boulderId: UUID) -> UploadTarget {
        switch self {
        case .wall(let wallId): .betaVideo(wallId: wallId, boulderId: boulderId)
        case .section(let gymId, let sectionId): .sectionVideo(gymId: gymId, sectionId: sectionId, boulderId: boulderId)
        }
    }
}
