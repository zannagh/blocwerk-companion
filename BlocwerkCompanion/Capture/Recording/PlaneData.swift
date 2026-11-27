import CoreVideo
import Foundation

/// A tightly packed copy of a single-plane pixel buffer (depth or confidence).
struct PlaneData: Sendable {
    var width: Int
    var height: Int
    var format: PlaneFormat
    var bytes: Data

    init(width: Int, height: Int, format: PlaneFormat, bytes: Data) {
        self.width = width
        self.height = height
        self.format = format
        self.bytes = bytes
    }

    /// Copies row by row, dropping any row padding. Returns nil when the buffer cannot be read.
    init?(copying buffer: CVPixelBuffer, format: PlaneFormat) {
        guard CVPixelBufferLockBaseAddress(buffer, .readOnly) == kCVReturnSuccess else {
            return nil
        }
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        let width = CVPixelBufferGetWidth(buffer)
        let height = CVPixelBufferGetHeight(buffer)
        let stride = CVPixelBufferGetBytesPerRow(buffer)
        let rowLength = width * format.bytesPerPixel
        guard let base = CVPixelBufferGetBaseAddress(buffer), rowLength <= stride else {
            return nil
        }
        var bytes = Data(capacity: rowLength * height)
        for row in 0..<height {
            let start = base.advanced(by: row * stride)
            bytes.append(start.assumingMemoryBound(to: UInt8.self), count: rowLength)
        }
        self.init(width: width, height: height, format: format, bytes: bytes)
    }
}
