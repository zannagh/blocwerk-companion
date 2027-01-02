import simd

/// The wall from the rim down to the plane, and the flat back. The hold's own surface is not bent: where the rim stands
/// above the plane, as along a part cut off, the wall bridges it.
struct HoldBack {
    /// A point of the rim this far above its lowest one is raised: the outline under it may be smoothed.
    private static let raised: Float = 0.001
    private static let smoothings = 3
    private static let mostSmoothings = 60

    static func closing(_ loop: OpenEdges.Loop, of mesh: HoldMesh) -> HoldMesh? {
        let rim = loop.points.map { mesh.positions[$0] }
        guard let outline = outline(under: rim), let back = PolygonTriangles.of(outline) else {
            return nil
        }
        var added = wall(from: rim, to: outline)
        let first = UInt32(added.positions.count)
        for point in outline {
            added.positions.append([point.x, point.y, 0])
            added.normals.append([0, 0, -1])
        }
        // Seen from behind, so the other way round.
        added.indices += back.flatMap { [first + UInt32($0.z), first + UInt32($0.y), first + UInt32($0.x)] }
        added.textureCoordinates = Array(repeating: .zero, count: added.positions.count)
        return added
    }

    /// The outline on the wall, straight under the rim but smooth under its raised parts, and never crossing itself.
    private static func outline(under rim: [SIMD3<Float>]) -> [SIMD2<Float>]? {
        let lowest = rim.map(\.z).min() ?? 0
        var outline = rim.map { SIMD2($0.x, $0.y) }
        var movable = Set(rim.indices.filter { rim[$0].z > lowest + raised })
        for round in 0..<mostSmoothings {
            let crossed = round < smoothings ? [] : PolygonTriangles.crossings(in: outline)
            if round >= smoothings, crossed.isEmpty {
                return outline
            }
            movable.formUnion(crossed)
            let before = outline
            for index in movable {
                let count = before.count
                outline[index] = (before[(index + count - 1) % count] + 2 * before[index]
                    + before[(index + 1) % count]) / 4
            }
        }
        return nil
    }

    private static func wall(from rim: [SIMD3<Float>], to outline: [SIMD2<Float>]) -> HoldMesh {
        let count = rim.count
        var wall = HoldMesh()
        wall.positions = rim + outline.map { SIMD3($0.x, $0.y, 0) }
        var normals = Array(repeating: SIMD3<Float>.zero, count: count * 2)
        for a in 0..<count {
            let b = (a + 1) % count
            // The hold's triangle runs from a to b, so the wall's run from b to a.
            for triangle in [[b, a, count + a], [b, count + a, count + b]] {
                let corners = triangle.map { wall.positions[$0] }
                let places = MeshPieces.places(of: corners)
                guard Set(places).count == 3 else {
                    continue
                }
                let normal = simd_cross(corners[1] - corners[0], corners[2] - corners[0])
                triangle.forEach { normals[$0] += normal }
                wall.indices += triangle.map { UInt32($0) }
            }
        }
        wall.normals = normals.map { simd_length($0) > 0 ? simd_normalize($0) : [0, 0, -1] }
        return wall
    }
}
