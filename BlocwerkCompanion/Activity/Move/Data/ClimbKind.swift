import Foundation

/// The two kinds of own climb whose day can change: a tick on a boulder (attempt) and a climb by grade (gym ascent).
enum ClimbKind: Equatable, Sendable {
    case attempt
    case gymAscent

    func path(of id: UUID) -> String {
        switch self {
        case .attempt: "/api/v1/me/attempts/\(WallPaths.id(id))/time"
        case .gymAscent: "/api/v1/me/gym-ascents/\(WallPaths.id(id))/time"
        }
    }

    /// A tick keeps the clock time as it was picked; a climb by grade is always an instant.
    var timeIsWallClock: Bool { self == .attempt }
}
