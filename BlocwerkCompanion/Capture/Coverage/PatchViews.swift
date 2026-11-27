/// How often and from where one patch was seen.
struct PatchViews: Equatable, Sendable {
    var count = 0
    var bins: ViewBins = []

    /// One view; `bins` is its direction, plus `.lookingUp` when the camera was below.
    mutating func add(_ bin: ViewBins) {
        count += 1
        bins.insert(bin)
    }

    func status(facesDown: Bool) -> CoverageStatus {
        switch count {
        case 0: return .red
        case 1: return .orange
        default: break
        }
        let complete = count >= CoverageRules.greenViewCount
            && bins.contains(.frontal)
            && bins.obliqueCount >= CoverageRules.greenObliqueBins
            && (!facesDown || bins.contains(.lookingUp))
        return complete ? .green : .yellow
    }

    /// Faces down and has everything for green except the view from below.
    func onlyMissesBelow(facesDown: Bool) -> Bool {
        guard facesDown, !bins.contains(.lookingUp) else {
            return false
        }
        var withBelow = self
        withBelow.bins.insert(.lookingUp)
        return withBelow.status(facesDown: true) == .green
    }
}
