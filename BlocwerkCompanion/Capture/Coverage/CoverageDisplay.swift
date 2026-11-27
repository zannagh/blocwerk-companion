/// What the screen shows of the coverage.
struct CoverageDisplay: Equatable, Sendable {
    var summary = CoverageSummary()
    /// Every surfel on the reference plane, for the strip of the whole wall.
    var strip: [StripCell] = []
    var reference: ReferencePlane?
    /// Whether the reference was tapped rather than picked automatically.
    var referenceIsManual = false
    /// Rises with every change, so a view can skip redrawing an unchanged overlay.
    var version = 0
}
