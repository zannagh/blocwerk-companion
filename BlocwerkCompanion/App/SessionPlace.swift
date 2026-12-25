import Foundation

/// Where the live session is, as Browse needs it: a wall or a gym. A session in no place (by grade) has none.
enum SessionPlace: Hashable {
    case wall(UUID)
    case gym(UUID)

    init?(_ session: ClimbingSession?) {
        if let wallId = session?.wallId {
            self = .wall(wallId)
        } else if let gymId = session?.gymId {
            self = .gym(gymId)
        } else {
            return nil
        }
    }

    /// Its boulders: the wall's boulder browser. A gym has none of its own, its page lists the sections.
    var browser: WallRoute {
        switch self {
        case .wall(let id): .wallPage(wallId: id, page: .boulders)
        case .gym(let id): .gym(id)
        }
    }
}
