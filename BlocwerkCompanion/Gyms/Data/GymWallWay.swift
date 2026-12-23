import Foundation

/// How a gym's wall opens for this reader.
enum GymWallWay: Equatable {
    /// With the reader's account, as from My Walls.
    case member
    /// Read-only, as a public wall.
    case visitor
    /// The app reads public walls from blocwerk.app only; another instance's opens in the browser.
    case web

    init(to wallId: UUID, own: Set<UUID>, role: String?, readsPublicWalls: Bool) {
        // A role in the gym reaches its walls without a member row.
        if own.contains(wallId) || role != nil {
            self = .member
        } else {
            self = readsPublicWalls ? .visitor : .web
        }
    }

    /// The walls of the reader's own list; nil when it could not be read, which is not the same as having none.
    static func ownWalls(from source: (any WallDataSource)?) async -> Set<UUID>? {
        guard let source else {
            return []
        }
        do {
            return Set(try await source.wallList().walls.map(\.id))
        } catch {
            return nil
        }
    }
}
