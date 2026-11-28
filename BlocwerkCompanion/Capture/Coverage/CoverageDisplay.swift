/// What the screen shows of the coverage.
struct CoverageDisplay: Equatable, Sendable {
    var summary = CoverageSummary()
    /// The counted surfels on the reference plane, drawn off the main thread.
    var strip: StripImage?
    var reference: ReferencePlane?
    /// Whether the reference was tapped rather than picked automatically.
    var referenceIsManual = false
    /// Rises with every change, so a view can skip redrawing an unchanged overlay.
    var version = 0
}
