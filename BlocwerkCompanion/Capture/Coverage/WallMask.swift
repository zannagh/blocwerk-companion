/// Where the wall is in the camera image, in a coarse grid of cells (the image as the sensor
/// gives it, origin top left). The exposure is metered on these cells.
struct WallMask: Equatable, Sendable {
    static let columns = 16
    static let rows = 9

    private(set) var cells = [Bool](repeating: false, count: WallMask.columns * WallMask.rows)

    var count: Int {
        cells.filter(\.self).count
    }

    func contains(column: Int, row: Int) -> Bool {
        cells[row * Self.columns + column]
    }

    /// Marks the cell under an image point.
    mutating func mark(_ point: ProjectedPoint, in intrinsics: CameraIntrinsics) {
        let column = Int(point.pixel.x / Float(intrinsics.width) * Float(Self.columns))
        let row = Int(point.pixel.y / Float(intrinsics.height) * Float(Self.rows))
        guard column >= 0, row >= 0, column < Self.columns, row < Self.rows else {
            return
        }
        cells[row * Self.columns + column] = true
    }
}
