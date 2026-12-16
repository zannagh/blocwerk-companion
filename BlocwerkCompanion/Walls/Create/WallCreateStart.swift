import Foundation

/// How a new wall gets its first picture: a frontal photo (as before), or a 3D scan taken right after the wall is made.
enum WallCreateStart: Equatable, Sendable {
    case photo
    case scan
}
