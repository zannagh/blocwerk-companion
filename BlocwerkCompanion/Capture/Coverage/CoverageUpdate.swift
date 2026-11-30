struct CoverageUpdate: Sendable {
    var display: CoverageDisplay
    var hints: [CaptureHint]
    /// The coloured mesh, when it was worked out for this update.
    var overlay: [OverlayChunk]?
    /// Where the wall is in this frame's image, for metering the exposure.
    var wallMask: WallMask?
    /// The camera moved too fast for long enough: the amber ring shows.
    var isMovingTooFast = false
    /// The part of the wall the hint points at, for its marker.
    var target: HintTarget?
}
