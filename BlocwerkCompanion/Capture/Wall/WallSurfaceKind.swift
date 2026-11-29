/// What a wall surface is, seen from the climber facing the main wall. Hints name it.
enum WallSurfaceKind: String, CaseIterable, Sendable {
    /// Facing about the same way as the main wall, upright or leaning back.
    case wall
    /// Facing down at least 15° (`CoverageRules.facingDownBelow`): an overhang or a roof.
    case overhang
    case leftSideWall
    case rightSideWall

    var label: String {
        switch self {
        case .wall: "Wall"
        case .overhang: "Overhang"
        case .leftSideWall: "Left side wall"
        case .rightSideWall: "Right side wall"
        }
    }
}
