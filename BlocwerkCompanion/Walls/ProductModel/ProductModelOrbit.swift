import simd

/// Where the camera is, as the website's viewer keeps it: round the middle of the hold, +y up, looking at it.
struct ProductModelOrbit: Equatable, Sendable {
    /// Round the upright axis.
    var theta: Float = 0
    /// Down from straight above.
    var phi: Float = acos(1.2 / Float(1.2 * 1.2 + 3.4 * 3.4).squareRoot())
    /// In radii of the sphere round the hold.
    var distance = Float(1.2 * 1.2 + 3.4 * 3.4).squareRoot()

    static let closest: Float = 1.5
    static let farthest: Float = 8

    mutating func turn(across: Float, down: Float) {
        theta += across
        phi = min(.pi - 0.05, max(0.05, phi + down))
    }

    /// Above 1 comes closer.
    mutating func zoom(by factor: Float) {
        distance = min(Self.farthest, max(Self.closest, distance / max(factor, 0.001)))
    }

    func eye(radius: Float) -> SIMD3<Float> {
        radius * distance * SIMD3(sin(phi) * sin(theta), cos(phi), sin(phi) * cos(theta))
    }
}
