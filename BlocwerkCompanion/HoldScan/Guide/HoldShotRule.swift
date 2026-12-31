import simd

/// Decides whether the camera is in a good place for the next picture, and what to say when it is not.
struct HoldShotRule: Sendable {
    enum Answer: Equatable, Sendable {
        case shoot
        case tooClose
        case tooFar
        case lookAtHold
        case tooFlat
        case tooFast
        case moveOn

        var words: String {
            switch self {
            case .shoot, .moveOn: "Move slowly round the hold"
            case .tooClose: "Move back a little"
            case .tooFar: "Move closer"
            case .lookAtHold: "Point the camera at the box"
            case .tooFlat: "Come more to the front"
            case .tooFast: "Move more slowly"
            }
        }
    }

    /// Between two pictures, seen from the hold. Neighbours then share far more than the 70 % Apple asks for.
    static let spacing: Float = 13 * .pi / 180
    /// Metres per second. Faster, and indoors the pictures blur.
    static let topSpeed: Float = 0.3
    static let topTurn: Float = 0.7

    let box: HoldBox

    /// Nearer than 28 cm the main camera may not be sharp.
    var distances: ClosedRange<Float> {
        max(0.28, box.width * 0.8)...max(0.6, box.width * 2.2)
    }

    /// From the hold to the camera, in the hold's own axes.
    func direction(of camera: simd_float4x4) -> SIMD3<Float> {
        let away = SIMD3(camera.columns.3.x, camera.columns.3.y, camera.columns.3.z) - box.target
        let own = box.frame.inverse * SIMD4(away, 0)
        return simd_normalize(SIMD3(own.x, own.y, own.z))
    }

    /// - Parameters:
    ///   - speed: metres per second.
    ///   - turn: radians per second.
    ///   - taken: the directions of the pictures so far.
    func answer(camera: simd_float4x4, speed: Float, turn: Float, taken: [SIMD3<Float>]) -> Answer {
        let away = SIMD3(camera.columns.3.x, camera.columns.3.y, camera.columns.3.z) - box.target
        let distance = simd_length(away)
        if distance < distances.lowerBound {
            return .tooClose
        }
        if distance > distances.upperBound {
            return .tooFar
        }
        let back = SIMD3(camera.columns.2.x, camera.columns.2.y, camera.columns.2.z)
        if simd_dot(simd_normalize(back), away / distance) < 0.94 {
            return .lookAtHold
        }
        let direction = direction(of: camera)
        if HoldCoverage.field(of: direction) == nil {
            return .tooFlat
        }
        let limit = cos(Self.spacing)
        if taken.contains(where: { simd_dot($0, direction) > limit }) {
            return .moveOn
        }
        return speed > Self.topSpeed || turn > Self.topTurn ? .tooFast : .shoot
    }
}
