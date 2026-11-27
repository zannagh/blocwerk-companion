/// The coverage helper's result when the recording ended.
struct CoverageReport: Codable, Equatable, Sendable {
    /// Share of the wall's area that is green, 0...100.
    var percentGreen: Float
    var patchSizeMeters: Float
    /// How many patches were seen from each view bin (frontal, fromLeft, fromRight, fromAbove,
    /// fromBelow, lookingUp).
    var bins: [String: Int]

    init(_ summary: CoverageSummary) {
        percentGreen = (summary.greenFraction * 1000).rounded() / 10
        patchSizeMeters = CoverageRules.surfelSize
        bins = summary.binPatchCounts
    }
}
