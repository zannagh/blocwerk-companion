import simd
@testable import Blocwerk

/// A small climbing room as an ARKit-like mesh without classification: a vertical wall with a
/// 30° overhang above it, a side wall on the left, the floor, the ceiling, a back wall, a hold on
/// the wall and a bag standing in the room.
enum RoomFixture {
    static let floor: Float = -1.4
    static let reference = ReferencePlane(point: [0, 0, -2], normal: [0, 0, 1])

    /// Each quad's corners, counter-clockwise seen from the side its normal points to.
    static let quads: [String: [SIMD3<Float>]] = [
        "wall": [[-2, -1.4, -2], [2, -1.4, -2], [2, 0.6, -2], [-2, 0.6, -2]],
        "overhang": [[-2, 0.6, -2], [2, 0.6, -2], [2, 2, -1.19], [-2, 2, -1.19]],
        "leftSide": [[-2, -1.4, 0], [-2, -1.4, -2], [-2, 2, -2], [-2, 2, 0]],
        "floor": [[-2, -1.4, 0], [2, -1.4, 0], [2, -1.4, -2], [-2, -1.4, -2]],
        "ceiling": [[-2, 2.6, -2], [2, 2.6, -2], [2, 2.6, 2], [-2, 2.6, 2]],
        "back": [[2, -1.4, 2.5], [-2, -1.4, 2.5], [-2, 2, 2.5], [2, 2, 2.5]],
        "hold": [[0.4, -0.2, -1.9], [0.6, -0.2, -1.9], [0.6, 0, -1.9], [0.4, 0, -1.9]],
        "bag": [[0.5, -1.2, 0.5], [0.9, -1.2, 0.5], [0.9, -0.8, 0.5], [0.5, -0.8, 0.5]],
    ]

    static func mesh(_ names: [String] = Array(quads.keys)) -> MeshSnapshot {
        var mesh = MeshSnapshot()
        for name in names.sorted() {
            guard let corners = quads[name] else {
                continue
            }
            for triangle in [
                SurfaceTriangle(a: corners[0], b: corners[1], c: corners[2]),
                SurfaceTriangle(a: corners[0], b: corners[2], c: corners[3]),
            ] {
                for piece in triangle.split(spacing: 0.08) {
                    mesh.append(vertices: [piece.a, piece.b, piece.c], indices: [0, 1, 2], classifications: [0])
                }
            }
        }
        return mesh
    }

    /// The model of the whole room, with the camera having been as low as `lowestCamera`.
    static func model(lowestCamera: Float = -0.6) -> (WallModel, [SurfelKey: Surfel]) {
        var map = SurfelMap()
        map.setMesh(mesh())
        let model = WallModelBuilder.build(map.surfels, reference: reference, lowestCamera: lowestCamera)
        return (model, map.surfels)
    }
}
