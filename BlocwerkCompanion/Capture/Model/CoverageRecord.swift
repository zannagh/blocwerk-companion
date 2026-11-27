/// The coverage helper's verdict when the recording ended.
struct CoverageRecord: Codable, Equatable, Sendable {
    var patchSize: Float
    var patchCount: Int
    /// Square metres of wall surface inside the box.
    var area: Float
    /// Share of that area seen well enough (green), 0...1.
    var greenFraction: Float

    init(_ summary: CoverageSummary) {
        patchSize = CoverageRules.patchSize
        patchCount = summary.patchCount
        area = summary.totalArea
        greenFraction = summary.greenFraction
    }
}
