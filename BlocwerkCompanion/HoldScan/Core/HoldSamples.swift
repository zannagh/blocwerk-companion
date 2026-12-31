import CoreGraphics
import CoreVideo
import Foundation
import ImageIO
import RealityKit

/// The pictures of the app's own guide as input for Apple's computation, with the depth of the LiDAR scanner. Read one
/// at a time: all of them together do not fit into an iPhone's memory.
struct HoldSamples: Sequence {
    let folder: HoldScanFolder
    let pictures: [HoldPicture]

    func makeIterator() -> AnyIterator<PhotogrammetrySample> {
        var rest = pictures.makeIterator()
        return AnyIterator {
            while let picture = rest.next() {
                if let sample = autoreleasepool(invoking: { Self.sample(picture, in: folder) }) {
                    return sample
                }
            }
            return nil
        }
    }

    private static func sample(_ picture: HoldPicture, in folder: HoldScanFolder) -> PhotogrammetrySample? {
        let file = folder.pictures.appending(path: picture.imageFile)
        guard let source = CGImageSourceCreateWithURL(file as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              let buffer = pixelBuffer(image)
        else {
            return nil
        }
        var sample = PhotogrammetrySample(id: picture.number, image: buffer)
        if let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] {
            sample.metadata = properties
        }
        sample.depthDataMap = depth(of: picture, in: folder)
        return sample
    }

    private static func pixelBuffer(_ image: CGImage) -> CVPixelBuffer? {
        guard let buffer = makeBuffer(image.width, image.height, kCVPixelFormatType_32BGRA) else {
            return nil
        }
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        let context = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer), width: image.width, height: image.height, bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer), space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        context?.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return context == nil ? nil : buffer
    }

    private static func depth(of picture: HoldPicture, in folder: HoldScanFolder) -> CVPixelBuffer? {
        guard let width = picture.depthWidth, let height = picture.depthHeight,
              let data = try? Data(contentsOf: folder.pictures.appending(path: picture.depthFile)),
              data.count == width * height * 4,
              let buffer = makeBuffer(width, height, kCVPixelFormatType_DepthFloat32)
        else {
            return nil
        }
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        guard let base = CVPixelBufferGetBaseAddress(buffer) else {
            return nil
        }
        let rowBytes = CVPixelBufferGetBytesPerRow(buffer)
        data.withUnsafeBytes { bytes in
            for row in 0..<height {
                let from = UnsafeRawBufferPointer(rebasing: bytes[(row * width * 4)..<((row + 1) * width * 4)])
                (base + row * rowBytes).copyMemory(from: from.baseAddress!, byteCount: width * 4)
            }
        }
        return buffer
    }

    private static func makeBuffer(_ width: Int, _ height: Int, _ format: OSType) -> CVPixelBuffer? {
        var buffer: CVPixelBuffer?
        let options = [kCVPixelBufferIOSurfacePropertiesKey: [:] as CFDictionary] as CFDictionary
        CVPixelBufferCreate(nil, width, height, format, options, &buffer)
        return buffer
    }
}
