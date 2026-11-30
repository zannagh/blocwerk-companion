import simd

/// Words for a target seen from the camera: where it is and what to do, with numbers.
enum TargetHint {
    static func hint(for target: HintTarget, map: SurfelMap, camera: CoverageCamera) -> CaptureHint {
        let direction = HintDirection(of: target.centre, from: camera)
        return .target(place(of: target, direction: direction, camera: camera), need(of: target, map: map, camera: camera), direction)
    }

    static func place(of target: HintTarget, direction: HintDirection, camera: CoverageCamera) -> HintPlace {
        if direction == .ahead {
            return .thisArea
        }
        if target.kind == .overhang, target.centre.y > camera.position.y + 0.3 {
            return .overhangAbove
        }
        return .surface(target.kind, direction)
    }

    static func need(of target: HintTarget, map: SurfelMap, camera: CoverageCamera) -> TargetNeed {
        switch target.need {
        case .notSeen: return .notSeen
        case .fromTheSide: return .fromTheSide
        case .fromBelow: return .fromBelow
        case .closer: return closer(target, map: map, camera: camera)
        }
    }

    /// The most distance that still gives the green sharpness at the current angle, rounded down
    /// to 10 cm, within the range views count from.
    private static func closer(_ target: HintTarget, map: SurfelMap, camera: CoverageCamera) -> TargetNeed {
        let offset = camera.position - target.centre
        let now = simd_length(offset)
        let cosine = max(simd_dot(offset / max(now, 1e-3), target.normal), 0.2)
        let sharp = map.greenMillimetresPerPixel * camera.intrinsics.fx * cosine / 1000
        let need = (min(sharp, CoverageRules.distance.upperBound) * 10).rounded(.down) / 10
        guard now > need else {
            return .straighter
        }
        return .closer(now: (now * 10).rounded() / 10, need: need)
    }
}
