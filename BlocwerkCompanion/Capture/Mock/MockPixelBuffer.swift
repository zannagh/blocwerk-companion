import CoreVideo

enum MockPixelBuffer {
    /// A BGRA pixel buffer the video encoder takes.
    static func make(from image: RasterImage) -> CVPixelBuffer? {
        var buffer: CVPixelBuffer?
        let attributes = [kCVPixelBufferIOSurfacePropertiesKey: [String: String]()] as CFDictionary
        guard CVPixelBufferCreate(nil, image.width, image.height, kCVPixelFormatType_32BGRA, attributes, &buffer)
                == kCVReturnSuccess,
              let buffer,
              CVPixelBufferLockBaseAddress(buffer, []) == kCVReturnSuccess
        else {
            return nil
        }
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        guard let base = CVPixelBufferGetBaseAddress(buffer) else {
            return nil
        }
        let stride = CVPixelBufferGetBytesPerRow(buffer)
        let rowBytes = image.width * 4
        image.pixels.withUnsafeBytes { pixels in
            guard let source = pixels.baseAddress else {
                return
            }
            for row in 0..<image.height {
                base.advanced(by: row * stride).copyMemory(from: source.advanced(by: row * rowBytes), byteCount: rowBytes)
            }
        }
        return buffer
    }
}
