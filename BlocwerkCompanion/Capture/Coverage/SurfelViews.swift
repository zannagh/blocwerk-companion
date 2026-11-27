/// From where and how sharply one surfel was seen. It only ever improves, and a view that adds
/// no new direction and no sharper detail changes nothing.
struct SurfelViews: Equatable, Sendable {
    var bins: ViewBins = []
    /// The sharpest view so far, in millimetres of surface per image pixel.
    var bestMillimetresPerPixel: Float?

    /// - Returns: whether the view improved anything.
    @discardableResult
    mutating func add(_ bin: ViewBins, millimetresPerPixel: Float) -> Bool {
        let before = self
        bins.formUnion(bin)
        bestMillimetresPerPixel = min(bestMillimetresPerPixel ?? .infinity, millimetresPerPixel)
        return self != before
    }

    /// - Parameter isConfined: there is no room in front for a frontal view; then a sharp
    ///   enough view from any direction is enough.
    func status(
        facesDown: Bool, greenMillimetresPerPixel: Float = CoverageRules.greenMillimetresPerPixel,
        isConfined: Bool = false
    ) -> CoverageStatus {
        guard let sharpest = bestMillimetresPerPixel else {
            return .red
        }
        if isConfined {
            return sharpest <= greenMillimetresPerPixel ? .green : .yellow
        }
        let directions = bins.subtracting(.lookingUp).rawValue.nonzeroBitCount
        if directions <= 1, !bins.contains(.frontal) {
            return .orange
        }
        let complete = bins.contains(.frontal)
            && bins.obliqueCount >= CoverageRules.greenObliqueBins
            && (!facesDown || bins.contains(.lookingUp))
            && sharpest <= greenMillimetresPerPixel
        return complete ? .green : .yellow
    }

    /// Faces down and has everything for green except the view from below.
    func onlyMissesBelow(facesDown: Bool, greenMillimetresPerPixel: Float) -> Bool {
        guard facesDown, !bins.contains(.lookingUp) else {
            return false
        }
        var withBelow = self
        withBelow.bins.insert(.lookingUp)
        return withBelow.status(facesDown: true, greenMillimetresPerPixel: greenMillimetresPerPixel) == .green
    }
}
