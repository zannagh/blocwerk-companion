/// What the guidance looks at for one frame.
struct GuidanceInput: Equatable, Sendable {
    var observation: FrameObservation
    /// Expected motion blur in pixels.
    var blurPixels: Float
    /// Seconds.
    var exposureDuration: Double
    /// ARKit's ambient light estimate; nil when there is none.
    var ambientIntensity: Double?
    var summary: CoverageSummary
    /// Where the weakest nearby part is and what it needs.
    var weakSpot: CaptureHint?
}
