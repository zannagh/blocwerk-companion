import simd

/// From where and how sharply one surfel was seen. It only ever improves, and a view that adds
/// no new direction and no sharper detail changes nothing.
///
/// Green: one sharp view (close enough, `greenMillimetresPerPixel`, from a steady frame) and one
/// other usable view at least `CoverageRules.secondViewDegrees` away from it; a downward surface
/// also needs a view of its underside (`ViewSample.seesUnderside`).
struct SurfelViews: Equatable, Sendable {
    /// Directions kept per list; a direction closer than `distinctCosine` to a kept one adds nothing.
    static let keptDirections = 8
    private static let distinctCosine = cos(Float(10) * .pi / 180)
    private static let secondViewCosine = cos(CoverageRules.secondViewDegrees * .pi / 180)

    var bins: ViewBins = []
    /// The closest view so far, steady or not, in millimetres of surface per image pixel.
    var bestMillimetresPerPixel: Float?
    /// Directions (surfel to camera) of the sharp views.
    private(set) var sharpDirections: [SIMD3<Float>] = []
    /// Directions of all usable views.
    private(set) var directions: [SIMD3<Float>] = []
    /// Two usable views at least the second-view angle apart.
    private(set) var hasSpread = false
    /// A sharp view and another one at least the second-view angle from it.
    private(set) var hasSharpPair = false
    private(set) var seesUnderside = false

    /// - Returns: whether the view improved anything.
    @discardableResult
    /// - Parameter isSteady: the frame's motion blur was under the limit.
    mutating func add(
        _ view: ViewSample, millimetresPerPixel: Float, greenMillimetresPerPixel: Float, isSteady: Bool = true
    ) -> Bool {
        let before = self
        bins.formUnion(view.bin)
        bestMillimetresPerPixel = min(bestMillimetresPerPixel ?? .infinity, millimetresPerPixel)
        seesUnderside = seesUnderside || view.seesUnderside
        let isSharp = isSteady && millimetresPerPixel <= greenMillimetresPerPixel
        let apart = { (other: SIMD3<Float>) in simd_dot(other, view.direction) <= Self.secondViewCosine }
        if !hasSpread, directions.contains(where: apart) {
            hasSpread = true
        }
        if !hasSharpPair, (isSharp && directions.contains(where: apart)) || sharpDirections.contains(where: apart) {
            hasSharpPair = true
        }
        Self.keep(view.direction, in: &directions)
        if isSharp {
            Self.keep(view.direction, in: &sharpDirections)
        }
        return self != before
    }

    /// - Parameter isConfined: there is no room for a second angle; then one sharp view is enough.
    func status(
        facesDown: Bool, greenMillimetresPerPixel: Float = CoverageRules.greenMillimetresPerPixel,
        isConfined: Bool = false
    ) -> CoverageStatus {
        guard bestMillimetresPerPixel != nil else {
            return .red
        }
        let underside = !facesDown || seesUnderside
        if isConfined {
            return hasSharpView && underside ? .green : .yellow
        }
        guard hasSpread || hasSharpPair else {
            return .orange
        }
        return hasSharpPair && underside ? .green : .yellow
    }

    /// Seen close enough from a steady frame at least once.
    var hasSharpView: Bool {
        !sharpDirections.isEmpty
    }

    /// Faces down and has everything for green except a view of its underside.
    func onlyMissesBelow(facesDown: Bool) -> Bool {
        facesDown && !seesUnderside && hasSharpPair
    }

    private static func keep(_ direction: SIMD3<Float>, in list: inout [SIMD3<Float>]) {
        guard list.count < keptDirections, !list.contains(where: { simd_dot($0, direction) >= distinctCosine }) else {
            return
        }
        list.append(direction)
    }
}
