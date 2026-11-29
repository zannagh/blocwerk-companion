import CoreVideo

/// Measures how bright the wall is in a camera image: the mean luma (0…1) of the wall's cells,
/// sampled sparsely. Without enough wall in view it weighs the middle of the image.
enum WallMeter {
    /// Fewer wall cells than this fall back to the middle of the image.
    static let minimumCells = 4
    /// Samples per cell, each way.
    private static let samples = 4

    /// The luma plane of a 4:2:0 camera image (ARKit's full-range Y'CbCr).
    static func luma(of buffer: CVPixelBuffer, mask: WallMask?) -> Float? {
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard CVPixelBufferGetPlaneCount(buffer) >= 1,
              let base = CVPixelBufferGetBaseAddressOfPlane(buffer, 0)
        else {
            return nil
        }
        let width = CVPixelBufferGetWidthOfPlane(buffer, 0)
        let height = CVPixelBufferGetHeightOfPlane(buffer, 0)
        let bytesPerRow = CVPixelBufferGetBytesPerRowOfPlane(buffer, 0)
        let plane = UnsafeRawBufferPointer(start: base, count: bytesPerRow * height)
        return luma(of: plane, width: width, height: height, bytesPerRow: bytesPerRow, mask: mask)
    }

    static func luma(
        of plane: UnsafeRawBufferPointer, width: Int, height: Int, bytesPerRow: Int, mask: WallMask?
    ) -> Float? {
        let useMask = (mask?.count ?? 0) >= minimumCells
        var sum: Float = 0
        var weights: Float = 0
        for row in 0..<WallMask.rows {
            for column in 0..<WallMask.columns {
                let weight = useMask
                    ? (mask?.contains(column: column, row: row) == true ? 1 : 0)
                    : centreWeight(column: column, row: row)
                guard weight > 0 else {
                    continue
                }
                sum += weight * cellMean(plane, column: column, row: row, width: width, height: height, bytesPerRow: bytesPerRow)
                weights += weight
            }
        }
        return weights > 0 ? sum / weights : nil
    }

    private static func cellMean(
        _ plane: UnsafeRawBufferPointer, column: Int, row: Int, width: Int, height: Int, bytesPerRow: Int
    ) -> Float {
        var total = 0
        for j in 0..<samples {
            let y = (row * samples + j) * height / (WallMask.rows * samples) + height / (WallMask.rows * samples * 2)
            for i in 0..<samples {
                let x = (column * samples + i) * width / (WallMask.columns * samples) + width / (WallMask.columns * samples * 2)
                total += Int(plane[min(y, height - 1) * bytesPerRow + min(x, width - 1)])
            }
        }
        return Float(total) / Float(samples * samples * 255)
    }

    /// The middle half of the image counts fully, the rest a quarter.
    private static func centreWeight(column: Int, row: Int) -> Float {
        let middleColumn = column >= WallMask.columns / 4 && column < WallMask.columns * 3 / 4
        let middleRow = row >= WallMask.rows / 4 && row < WallMask.rows * 3 / 4 + 1
        return middleColumn && middleRow ? 1 : 0.25
    }
}
