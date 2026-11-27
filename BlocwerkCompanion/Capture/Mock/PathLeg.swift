import simd

/// One straight move of the virtual camera: position and aim point slide from start to end.
struct PathLeg: Equatable, Sendable {
    var from: SIMD3<Float>
    var to: SIMD3<Float>
    var lookFrom: SIMD3<Float>
    var lookTo: SIMD3<Float>
    /// Seconds.
    var duration: Double

    /// A sideways sweep at one height and distance, aiming `aim` metres ahead of the camera.
    static func sweep(
        x: ClosedRange<Float>, reversed: Bool = false, y: Float, z: Float,
        aim: SIMD3<Float>, speed: Float = 0.45
    ) -> PathLeg {
        let start = SIMD3<Float>(reversed ? x.upperBound : x.lowerBound, y, z)
        let end = SIMD3<Float>(reversed ? x.lowerBound : x.upperBound, y, z)
        return PathLeg(
            from: start, to: end, lookFrom: start + aim, lookTo: end + aim,
            duration: Double((x.upperBound - x.lowerBound) / speed))
    }

    /// A short walk between two sweeps.
    static func move(from a: PathLeg, to b: PathLeg, duration: Double = 1.2) -> PathLeg {
        PathLeg(from: a.to, to: b.from, lookFrom: a.lookTo, lookTo: b.lookFrom, duration: duration)
    }
}
