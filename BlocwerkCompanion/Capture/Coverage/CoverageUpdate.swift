struct CoverageUpdate: Sendable {
    var display: CoverageDisplay
    var hints: [CaptureHint]
    /// The coloured mesh, when it was worked out for this update.
    var overlay: [OverlayGeometry]?
}
