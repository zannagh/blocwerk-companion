/// Which weak parts of the wall the hint may point at in a stage.
enum TargetFocus: Equatable, Sendable {
    /// Any part within reach (v2's hint).
    case anywhere
    /// The main wall and overhangs, filmed in strips.
    case mainSurfaces
    /// What strips miss: side walls, the walls of a recess, overhangs that need a view from
    /// below. Looked for along the whole wall, not only near the camera.
    case specialAreas

    /// Cells this close to the camera count, in metres.
    var reach: Float {
        self == .specialAreas ? 12 : TargetFinder.reach
    }

    func includes(kind: WallSurfaceKind, need: HintNeed, isConfined: Bool) -> Bool {
        let special = kind == .leftSideWall || kind == .rightSideWall || need == .fromBelow || isConfined
        switch self {
        case .anywhere: return true
        case .mainSurfaces: return !special
        case .specialAreas: return special
        }
    }
}
