import simd

/// The mock's stand-in for ARKit's growing mesh: the scene cut into small triangles that appear
/// once the virtual camera has seen them within LiDAR range.
struct MockMeshReveal: Sendable {
    static let spacing: Float = 0.08
    /// LiDAR range in metres.
    static let range: Float = 5

    private let pieces: [SurfaceTriangle]
    /// ARMeshClassification raw value per piece: 1 wall, 2 floor.
    private let classes: [UInt8]
    private var revealed: [Bool]
    private(set) var revealedCount = 0

    init(scene: any MockScene) {
        var pieces: [SurfaceTriangle] = []
        var classes: [UInt8] = []
        for item in scene.triangles {
            let split = item.triangle.split(spacing: Self.spacing)
            pieces.append(contentsOf: split)
            classes.append(contentsOf: Array(repeating: item.isWall ? 1 : 2, count: split.count))
        }
        self.pieces = pieces
        self.classes = classes
        revealed = Array(repeating: false, count: pieces.count)
    }

    /// Reveals what the camera sees now. Returns whether anything new appeared.
    @discardableResult
    mutating func reveal(from camera: CoverageCamera, visibility: some VisibilityTesting) -> Bool {
        var changed = false
        for index in pieces.indices where !revealed[index] {
            let piece = pieces[index]
            let centre = (piece.a + piece.b + piece.c) / 3
            guard simd_distance(centre, camera.position) <= Self.range,
                  let point = camera.project(centre), visibility.isVisible(point)
            else {
                continue
            }
            revealed[index] = true
            revealedCount += 1
            changed = true
        }
        return changed
    }

    /// What has appeared so far, as a classified mesh.
    var mesh: MeshSnapshot {
        var mesh = MeshSnapshot()
        for index in pieces.indices where revealed[index] {
            let piece = pieces[index]
            mesh.append(vertices: [piece.a, piece.b, piece.c], indices: [0, 1, 2], classifications: [classes[index]])
        }
        return mesh
    }
}
