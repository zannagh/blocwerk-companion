import simd

/// Counts the squares of the wall that points cover. Unlike the number of points it does not favour a hold's rough,
/// colourful face over bare wood, where the computation finds few.
struct AreaMap {
    private let toOwn: simd_float4x4
    private let radius: Float
    private let side: Float
    private let columns: Int

    init(box: HoldBox, radius: Float) {
        toOwn = box.frame.inverse
        self.radius = radius
        side = max(0.01, box.width / 20)
        columns = Int((2 * radius / side).rounded(.up)) + 1
    }

    func cells(of points: [SIMD3<Float>]) -> Int {
        var covered = [Bool](repeating: false, count: columns * columns)
        var count = 0
        for point in points {
            let own = toOwn * SIMD4(point, 1)
            let column = Int((own.x + radius) / side)
            let row = Int((own.y + radius) / side)
            guard column >= 0, row >= 0, column < columns, row < columns, !covered[row * columns + column] else {
                continue
            }
            covered[row * columns + column] = true
            count += 1
        }
        return count
    }
}
