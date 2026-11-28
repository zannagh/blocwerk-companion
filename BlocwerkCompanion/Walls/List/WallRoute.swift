import Foundation

/// A page pushed on the Walls tab.
enum WallRoute: Hashable {
    case wall(UUID)
    case boulder(wallId: UUID, boulderId: UUID)
    case member(UUID)

    /// The same page on the web app.
    var webPath: String {
        switch self {
        case .wall(let wallId):
            "/walls/\(WallPaths.id(wallId))"
        case .boulder(let wallId, let boulderId):
            "/walls/\(WallPaths.id(wallId))/boulders/\(WallPaths.id(boulderId))"
        case .member(let userId):
            "/profile/\(WallPaths.id(userId))"
        }
    }
}
