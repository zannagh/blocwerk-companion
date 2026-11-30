import simd

/// Turns the nearest weak surface into one move for a stalled climber: sideways or up/down
/// when it is off to a side, else closer, further, from below or from the side, by what it
/// lacks.
enum StallCoach {
    /// Closer than this the coach says step back, in metres (the strips' band is 0.8–1.2 m).
    static let tooClose: Float = 0.8

    static func advice(for target: HintTarget, map: SurfelMap, camera: CoverageCamera, isFarStage: Bool) -> StallAdvice {
        let surface = name(of: target, map: map)
        let direction = HintDirection(of: target.centre, from: camera)
        let distance = simd_distance(camera.position, target.centre)
        switch direction {
        case .left, .right:
            return StallAdvice(move: .step(direction), surface: surface)
        case .up, .down:
            return StallAdvice(move: .point(direction), surface: surface)
        case .ahead:
            if isFarStage {
                return StallAdvice(move: distance < StageGoals.farFrom ? .further : .toTheSide, surface: surface)
            }
            return StallAdvice(move: move(for: target.need, distance: distance), surface: surface)
        }
    }

    private static func move(for need: HintNeed, distance: Float) -> StallAdvice.Move {
        if distance < tooClose {
            return .further
        }
        switch need {
        case .notSeen, .closer: return distance > 1.2 ? .closer : .toTheSide
        case .fromBelow: return .below
        case .fromTheSide, .steadier: return .toTheSide
        }
    }

    private static func name(of target: HintTarget, map: SurfelMap) -> String {
        if target.isConfined {
            return "the recess"
        }
        switch target.kind {
        case .wall: return "the wall"
        case .overhang: return "the overhang"
        case .leftSideWall, .rightSideWall: return "the " + target.kind.label.lowercased()
        }
    }
}
