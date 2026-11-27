import simd

/// Expected motion blur from two consecutive camera poses.
enum MotionBlur {
    /// Pixels the image moves during one exposure: turning (angular speed × focal length) plus
    /// moving sideways (speed / distance × focal length).
    static func pixels(
        from previous: CoverageCamera, to current: CoverageCamera, interval: Double,
        exposureDuration: Double, distance: Float?
    ) -> Float {
        guard interval > 0 else {
            return 0
        }
        let angle = acos(simd_dot(previous.forward, current.forward).clampedToUnit)
        let angularSpeed = angle / Float(interval)
        let speed = simd_distance(previous.position, current.position) / Float(interval)
        let translational = distance.map { speed / max($0, 0.3) } ?? 0
        return (angularSpeed + translational) * Float(exposureDuration) * current.intrinsics.fx
    }
}
