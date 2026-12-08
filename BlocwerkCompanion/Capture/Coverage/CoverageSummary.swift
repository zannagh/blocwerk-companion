/// The state of the whole wall at a glance.
struct CoverageSummary: Equatable, Sendable {
    /// Square metres per status.
    var area: [CoverageStatus: Float] = [:]
    /// Square metres with at least one close, steady view (`SurfelViews.hasSharpView`).
    var sharpArea: Float = 0
    /// The main surfaces (wall and overhangs, not a recess) that strips cover: their area, the
    /// part with a sharp view and the green part, in m².
    var mainArea: Float = 0
    var mainSharpArea: Float = 0
    var mainGreenArea: Float = 0
    var patchCount = 0
    /// The main surface's lean from vertical, in degrees (`WallModel.mainAngle`).
    var wallAngle: Int?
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

    var mainSharpShare: Float {
        mainArea > 0 ? mainSharpArea / mainArea : 0
    }

    var mainGreenShare: Float {
        mainArea > 0 ? mainGreenArea / mainArea : 0
    }

    var canFinish: Bool {
        greenFraction >= CoverageRules.finishFraction
    }
}
