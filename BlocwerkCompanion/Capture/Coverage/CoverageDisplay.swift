/// What the screen shows of the coverage: the patches with their colours and the totals.
struct CoverageDisplay: Equatable, Sendable {
    var patches: [ColoredPatch] = []
    var summary = CoverageSummary()
    /// Width and height of the wall box, for the strip.
    var wallSize = SIMD2<Float>(1, 1)
    /// Rises with every change, so a view can skip redrawing an unchanged overlay.
    var version = 0
}
