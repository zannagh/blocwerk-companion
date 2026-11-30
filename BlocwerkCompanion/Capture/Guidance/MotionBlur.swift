import simd

/// Expected motion blur from two consecutive camera poses.
enum MotionBlur {
    /// Pixels the image moves during one exposure: turning (the whole rotation, roll included,
    /// × focal length) plus moving sideways (speed / distance × focal length).
    static func pixels(
        from previous: CoverageCamera, to current: CoverageCamera, interval: Double,
        exposureDuration: Double, distance: Float?
    ) -> Float {
        guard interval > 0 else {
            return 0
        }
        let turn = simd_quatf(current.transform) * simd_quatf(previous.transform).inverse
        let angle = turn.angle > .pi ? 2 * .pi - turn.angle : turn.angle
        let angularSpeed = angle / Float(interval)
        let speed = simd_distance(previous.position, current.position) / Float(interval)
        let translational = distance.map { speed / max($0, 0.3) } ?? 0
        return (angularSpeed + translational) * Float(exposureDuration) * current.intrinsics.fx
    }
}
