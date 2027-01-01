import simd

/// Finds the wall behind a marked hold in the computed points. The depth sensor says roughly where it is, but may be
/// centimetres off; the pictures know it to a millimetre.
///
/// The wall is the largest flat surface in the box that is nearly parallel to the sensor's plane and has nothing behind
/// it. A volume, a big flat hold or a neighbour's face has the wall behind it.
struct ModelWall {
    /// How far the sensor may be off, in metres.
    static let reach: Float = 0.05
    /// Cosine of the angle the sensor's plane may be turned by: 14 degrees.
    private static let parallel: Float = 0.97
    private static let tolerance: Float = 0.003
    /// Points this far behind a surface belong to another one.
    private static let behind: ClosedRange<Float> = -0.1...(-0.006)
    /// Stray points: behind the wall they may cover this share of its own area.
    private static let strayShare = 0.2
    /// The wall covers at least this share of what was found in the box.
    private static let leastShare = 0.1
    private static let tries = 4000

    private let marked: HoldBox
    private let inBox: [SIMD3<Float>]
    /// Counting on some of the points is enough.
    private let sample: [SIMD3<Float>]
    private let map: AreaMap

    /// - Parameter points: the surroundings of the hold, in the phone's world.
    static func find(in points: [SIMD3<Float>], marked: HoldBox) -> HoldPlane? {
        ModelWall(points, marked).find()
    }

    private init(_ points: [SIMD3<Float>], _ marked: HoldBox) {
        self.marked = marked
        // To the corners of the box.
        let radius = marked.width * 0.75
        let inBox = points.filter { simd_distance(marked.plane.projected($0), marked.centre) < radius }
        self.inBox = inBox
        sample = stride(from: 0, to: inBox.count, by: max(1, inBox.count / 4000)).map { inBox[$0] }
        map = AreaMap(box: marked, radius: radius)
    }

    private func find() -> HoldPlane? {
        guard inBox.count >= 30 else {
            return nil
        }
        var random = SeededGenerator(state: 7)
        var best: HoldPlane?
        var bestArea = Int(Double(map.cells(of: sample)) * Self.leastShare)
        for _ in 0..<Self.tries {
            let corners = (0..<3).map { _ in inBox[Int.random(in: 0..<inBox.count, using: &random)] }
            if let plane = PlaneFit.plane(through: corners)?.turned(along: marked.plane.normal),
               let area = area(of: plane, moreThan: bestArea) {
                (best, bestArea) = (plane, area)
            }
        }
        guard var plane = best else {
            return nil
        }
        for _ in 0..<3 {
            let members = inBox.filter { abs(plane.height(of: $0)) < Self.tolerance }
            plane = PlaneFit.leastSquares(members)?.turned(along: marked.plane.normal) ?? plane
        }
        // The fit may have moved it to another surface.
        return area(of: plane, moreThan: 0) == nil ? nil : plane
    }

    /// The squares the plane covers, nil when it cannot be the wall or is not larger than `least`.
    private func area(of plane: HoldPlane, moreThan least: Int) -> Int? {
        guard simd_dot(plane.normal, marked.plane.normal) > Self.parallel,
              abs(plane.height(of: marked.centre)) < Self.reach
        else {
            return nil
        }
        let area = map.cells(of: sample.filter { abs(plane.height(of: $0)) < Self.tolerance })
        guard area > least else {
            return nil
        }
        let hidden = map.cells(of: sample.filter { Self.behind.contains(plane.height(of: $0)) })
        return Double(hidden) <= Self.strayShare * Double(area) ? area : nil
    }
}
