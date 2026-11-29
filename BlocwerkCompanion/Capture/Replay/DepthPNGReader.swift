#if DEBUG
import CoreGraphics
import Foundation
import ImageIO

/// Reads the package's depth (16-bit millimetres) and confidence (8-bit) PNGs back.
enum DepthPNGReader {
    struct Plane {
        var width: Int
        var height: Int
        /// Row by row, the raw sample values.
        var values: [UInt16]
    }

    static func plane(at url: URL) -> Plane? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              let data = image.dataProvider?.data as Data?
        else {
            return nil
        }
        let width = image.width
        let height = image.height
        let bytesPerRow = image.bytesPerRow
        let wide = image.bitsPerComponent == 16
        let bigEndian = image.bitmapInfo.contains(.byteOrder16Big)
        var values = [UInt16](repeating: 0, count: width * height)
        data.withUnsafeBytes { raw in
            for row in 0..<height {
                for column in 0..<width {
                    let index = row * width + column
                    if wide {
                        let word = raw.loadUnaligned(fromByteOffset: row * bytesPerRow + column * 2, as: UInt16.self)
                        values[index] = bigEndian ? UInt16(bigEndian: word) : word
                    } else {
                        values[index] = UInt16(raw[row * bytesPerRow + column])
                    }
                }
            }
        }
        return Plane(width: width, height: height, values: values)
    }

    /// Depth in metres with its confidence, ready for the coverage helper.
    static func visibility(depth: URL, confidence: URL, imageWidth: Int, imageHeight: Int) -> DepthMapVisibility? {
        guard let depthPlane = plane(at: depth) else {
            return nil
        }
        let confidencePlane = plane(at: confidence)
        return DepthMapVisibility(
            depth: depthPlane.values.map { Float($0) / 1000 },
            confidence: confidencePlane.map { $0.values.map { UInt8(clamping: $0) } },
            width: depthPlane.width, height: depthPlane.height,
            imageWidth: imageWidth, imageHeight: imageHeight)
    }
}
#endif
