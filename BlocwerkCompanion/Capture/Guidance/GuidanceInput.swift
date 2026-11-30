/// What the guidance looks at for one frame.
struct GuidanceInput: Equatable, Sendable {
    var observation: FrameObservation
    /// Seconds.
    var exposureDuration: Double
    /// The stage's own hint: the part of the wall to point at (with its place and need already
    /// in words), or what the stage asks for.
    var target: CaptureHint?
}
