/// Turns a frame's numbers into the one hint the climber sees, most urgent first: no wall in
/// view, too close for the depth sensor, a long exposure, then the part of the wall to film next.
/// Once all stages are done the only hint is to finish.
/// Moving too fast is not a hint but the amber ring (`MotionGuard`). Low light is no hint either:
/// the app sets the exposure itself, and ARKit's light estimate does not know it (it read "too
/// dark" for a whole well-lit recording at 1/2300 s). A real lack of light is a one-time note
/// at the start of recording (`CameraControl.isLightLow`).
enum CaptureGuidance {
    /// Closer than this, in metres, "Step back" shows: under 0.5 m the LiDAR gives no depth.
    /// It used to be 0.8 m, which nagged for a quarter of a real scan while its close strips
    /// were being filmed at 0.5–0.8 m.
    static let nearest: Float = 0.5
    static let longestExposure: Double = 1.0 / 50

    static func hint(for input: GuidanceInput) -> CaptureHint? {
        if input.target == .stage(.allDone) {
            return input.target
        }
        guard let distance = input.observation.medianDistance else {
            return .pointAtWall
        }
        if distance < nearest {
            return .stepBack
        }
        if input.exposureDuration > longestExposure {
            return .longExposure
        }
        return input.target
    }
}
