struct CoverageUpdate: Sendable {
    var display: CoverageDisplay
    var hints: [CaptureHint]
    /// The coloured mesh, when it was worked out for this update.
    var overlay: [OverlayChunk]?
    /// Where the wall is in this frame's image, for metering the exposure.
    var wallMask: WallMask?
}
