/// Where the hinted part of the wall is, in words the climber can act on.
enum HintPlace: Equatable, Hashable, Sendable {
    /// In front of the camera now.
    case thisArea
    case overhangAbove
    case surface(WallSurfaceKind, HintDirection)

    var text: String {
        switch self {
        case .thisArea: "This area"
        case .overhangAbove: "Overhang above you"
        case .surface(let kind, let direction):
            switch kind {
            case .leftSideWall, .rightSideWall: kind.label
            case .wall, .overhang: "\(kind.label) \(direction.phrase)"
            }
        }
    }
}
