import simd

/// Where something is, seen from the camera.
enum HintDirection: Equatable, Hashable, Sendable {
    case ahead
    case left
    case right
    case up
    case down

    /// Within about 15° of the viewing direction counts as ahead. Left, right, up and down are
    /// judged against gravity around the viewing direction, not the camera's own axes: ARKit's
    /// camera axes follow the sensor, which lies sideways when the phone is held upright.
    init(of point: SIMD3<Float>, from camera: CoverageCamera) {
        let look = camera.forward
        var right = simd_cross(look, SIMD3<Float>(0, 1, 0))
        right = simd_length(right) > 1e-3 ? simd_normalize(right) : SIMD3<Float>(1, 0, 0)
        let up = simd_cross(right, look)
        let offset = point - camera.position
        let forward = simd_dot(offset, look)
        let sideways = simd_dot(offset, right)
        let upwards = simd_dot(offset, up)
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

    /// After a surface's name: "Wall to your left".
    var phrase: String {
        switch self {
        case .ahead: "ahead"
        case .left: "to your left"
        case .right: "to your right"
        case .up: "above"
        case .down: "below"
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
