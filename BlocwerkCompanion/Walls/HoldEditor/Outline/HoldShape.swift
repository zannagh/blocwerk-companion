import Foundation

/// What a hold looks like on the photo: a circle, or an outline as offsets from its centre. A smooth outline is the curve
/// through a few points of its own; the curve is what everything draws, the points are what is edited.
struct HoldShape: Equatable, Sendable {
    /// Nil for a circle.
    private(set) var points: [DocumentPoint]?
    private(set) var control: [DocumentPoint]?
    /// Pocket holes, as offsets like the outline. Only an outline as the instance sent it has them: every other way to
    /// make a shape has none, as the instance drops them when it stores a reshaped one.
    private(set) var holes: [[DocumentPoint]]?

    static let circle = HoldShape()

    private init() {}

    /// An outline with corners.
    init(corners: [DocumentPoint]) {
        points = corners
    }

    /// The smooth outline through these points.
    init(through control: [DocumentPoint]) {
        points = OutlineSpline.densify(control)
        self.control = control
    }

    /// As the instance sent it. Points that the outline is no longer the curve of (it was cropped or cleaned up since)
    /// are left out: drawing with them would bring an old shape back.
    init(read points: [DocumentPoint]?, control: [DocumentPoint]?, holes: [[DocumentPoint]]? = nil) {
        self.points = points
        let rings = holes?.filter { $0.count >= 3 } ?? []
        if (points?.count ?? 0) >= 3, !rings.isEmpty {
            self.holes = rings
        }
        if let points, let control, OutlineSpline.isCurve(points, of: control) {
            self.control = control
        }
    }

    var isSmooth: Bool {
        control != nil
    }

    var hasOutline: Bool {
        (points?.count ?? 0) >= 3
    }

    /// The same outline as a curve; one with very many points keeps only its real corners to go through.
    var smoothed: HoldShape {
        guard let points, hasOutline, !isSmooth else {
            return self
        }
        return HoldShape(through: OutlineSpline.controlPoints(for: points))
    }

    /// The curve's own points joined by straight lines.
    var cornered: HoldShape {
        control.map(HoldShape.init(corners:)) ?? self
    }
}
