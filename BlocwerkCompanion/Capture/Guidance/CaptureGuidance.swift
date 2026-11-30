/// Turns a frame's numbers into the one hint the climber sees, most urgent first: no wall in
/// view, too close for the depth sensor, too dark, then the part of the wall to film next.
/// Moving too fast is not a hint but the amber ring (`MotionGuard`).
enum CaptureGuidance {
    /// Closer than this the LiDAR gives no depth, in metres.
    static let nearest: Float = 0.5
    static let minimumAmbientIntensity: Double = 250
    static let longestExposure: Double = 1.0 / 50

    static func hint(for input: GuidanceInput) -> CaptureHint? {
        guard let distance = input.observation.medianDistance else {
            return .pointAtWall
        }
        if distance < nearest {
            return .stepBack
        }
        if let ambient = input.ambientIntensity, ambient < minimumAmbientIntensity {
            return .tooDark
        }
        if input.exposureDuration > longestExposure {
            return .longExposure
        }
        return input.target
    }
}
