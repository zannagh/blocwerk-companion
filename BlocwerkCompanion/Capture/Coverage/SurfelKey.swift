import simd

/// A 10 cm cell of world space (coordinates divided by the cell size, rounded down).
struct SurfelKey: Hashable, Sendable {
    var x: Int32
    var y: Int32
    var z: Int32

    init(x: Int32, y: Int32, z: Int32) {
        self.x = x
        self.y = y
        self.z = z
    }

    init(_ point: SIMD3<Float>, size: Float = CoverageRules.surfelSize) {
        let cell = (point / size).rounded(.down)
        self.init(x: Int32(cell.x), y: Int32(cell.y), z: Int32(cell.z))
    }
}
