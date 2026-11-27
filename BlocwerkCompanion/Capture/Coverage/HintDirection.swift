import simd

/// Where something is, seen from the camera.
enum HintDirection: Equatable, Hashable, Sendable {
    case ahead
    case left
    case right
    case up
    case down

    /// Within about 15° of the viewing direction counts as ahead.
    init(of point: SIMD3<Float>, from camera: CoverageCamera) {
        let local = camera.transform.inverse * SIMD4<Float>(point, 1)
        let forward = -local.z
        let sideways = local.x
        let upwards = local.y
        if forward > 0, max(abs(sideways), abs(upwards)) < forward * 0.27 {
            self = .ahead
        } else if abs(sideways) >= abs(upwards) {
            self = sideways > 0 ? .right : .left
        } else {
            self = upwards > 0 ? .up : .down
        }
    }

    var label: String {
        switch self {
        case .ahead: "Ahead"
        case .left: "Left"
        case .right: "Right"
        case .up: "Up"
        case .down: "Down"
        }
    }

    var systemImage: String {
        switch self {
        case .ahead: "scope"
        case .left: "arrow.left"
        case .right: "arrow.right"
        case .up: "arrow.up"
        case .down: "arrow.down"
        }
    }
}
