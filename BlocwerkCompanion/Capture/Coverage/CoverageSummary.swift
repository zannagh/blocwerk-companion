/// The state of the whole wall at a glance.
struct CoverageSummary: Equatable, Sendable {
    /// Square metres per status.
    var area: [CoverageStatus: Float] = [:]
    var patchCount = 0
    /// Patches that face down and lack only the view from below.
    var missingBelowCount = 0
    /// How many patches were seen from each view bin, by bin name.
    var binPatchCounts: [String: Int] = [:]

    var totalArea: Float {
        area.values.reduce(0, +)
    }

    /// Share of the wall's area that is green, 0...1.
    var greenFraction: Float {
        let total = totalArea
        return total > 0 ? (area[.green] ?? 0) / total : 0
    }

    var canFinish: Bool {
        greenFraction >= CoverageRules.finishFraction
    }
}
