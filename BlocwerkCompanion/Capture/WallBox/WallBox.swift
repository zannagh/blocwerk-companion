import simd

/// The part of the room that is the wall, in ARKit world coordinates (metres, +Y up = gravity).
///
/// The base line runs along the floor from `floorStart` (left end, seen from the climber) to
/// `floorEnd`. The box rises `height` from the floor and reaches `front` metres out from the base
/// line towards the climber, so overhangs and volumes fit, and `back` metres behind it.
struct WallBox: Codable, Equatable, Sendable {
    var floorStart: SIMD3<Float>
    var floorEnd: SIMD3<Float>
    var height: Float
    var front: Float = 1.5
    var back: Float = 0.3

    static let up = SIMD3<Float>(0, 1, 0)

    /// Along the wall, left to right, horizontal.
    var right: SIMD3<Float> {
        let along = SIMD3<Float>(floorEnd.x - floorStart.x, 0, floorEnd.z - floorStart.z)
        return simd_length(along) > 1e-6 ? simd_normalize(along) : SIMD3<Float>(1, 0, 0)
    }

    /// Horizontal, pointing out of the wall towards the climber.
    var normal: SIMD3<Float> {
        simd_cross(right, Self.up)
    }

    var width: Float {
        simd_dot(floorEnd - floorStart, right)
    }

    /// The floor end of the left edge; the origin of the box's own axes.
    var origin: SIMD3<Float> {
        SIMD3<Float>(floorStart.x, (floorStart.y + floorEnd.y) / 2, floorStart.z)
    }

    /// The top of the left edge, the third of the manifest's three points.
    var top: SIMD3<Float> {
        origin + Self.up * height
    }

    /// Box coordinates: x along the wall, y up from the floor, z out of the wall.
    func local(_ point: SIMD3<Float>) -> SIMD3<Float> {
        let offset = point - origin
        return SIMD3<Float>(
            simd_dot(offset, right), simd_dot(offset, Self.up), simd_dot(offset, normal))
    }

    func world(_ local: SIMD3<Float>) -> SIMD3<Float> {
        origin + right * local.x + Self.up * local.y + normal * local.z
    }

    func contains(_ point: SIMD3<Float>) -> Bool {
        let p = local(point)
        return p.x >= 0 && p.x <= width && p.y >= 0 && p.y <= height && p.z >= -back && p.z <= front
    }

    /// The face on the base line: bottom left, bottom right, top right, top left.
    var faceCorners: [SIMD3<Float>] {
        [world([0, 0, 0]), world([width, 0, 0]), world([width, height, 0]), world([0, height, 0])]
    }

    /// The same box seen from the other side: used when the floor ends were tapped right to left.
    func flipped() -> WallBox {
        var box = self
        box.floorStart = floorEnd
        box.floorEnd = floorStart
        return box
    }
}

extension WallBox {
    /// The manifest's `wallBox`: the two floor ends and the top above the first, in ARKit world.
    var manifestPoints: [[Float]] {
        [floorStart, floorEnd, top].map { [$0.x, $0.y, $0.z] }
    }
}
