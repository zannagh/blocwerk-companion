/// Which surfels are the wall and which part of it each belongs to. Built from the mesh's
/// planar regions (`WallModelBuilder`); the percentage, the strip, the hints and the overlay
/// use only these surfels.
struct WallModel: Equatable, Sendable {
    var segments: [WallSegment] = []
    /// Each counted surfel's segment index.
    var segmentOf: [SurfelKey: Int] = [:]
    /// The height of the floor or mats found in the mesh, if any.
    var floor: Float?
    /// The top of the wall's upright surfaces.
    var top: Float?

    var counted: Set<SurfelKey> {
        Set(segmentOf.keys)
    }

    func segment(of key: SurfelKey) -> WallSegment? {
        segmentOf[key].map { segments[$0] }
    }

    /// Square metres per kind of surface.
    var areaByKind: [WallSurfaceKind: Float] {
        segments.filter { $0.area > 0 }.reduce(into: [:]) { $0[$1.kind, default: 0] += $1.area }
    }
}
