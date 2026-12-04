import CoreGraphics
import Foundation
import ImageIO
import Vision

/// Compares photos with Vision's image feature print, on this iPhone. All photos get the same size first: with a large
/// and a small one, the size changes the result more than the panel does.
struct VisionPanelImageMatcher: PanelImageMatching {
    static let longSide = 1_920
    /// Below this the panels of one wall are mixed up.
    static let shortestLongSide = 1_280

    @concurrent
    func distances(from photo: URL, to references: [PanelCell: Data]) async throws -> [PanelCell: Double] {
        let new = try source(CGImageSourceCreateWithURL(photo as CFURL, nil))
        let old = try references.mapValues { try source(CGImageSourceCreateWithData($0 as CFData, nil)) }
        let size = min(Self.longSide, ([new] + old.values).map(Self.longSide(of:)).min() ?? 0)
        guard size >= Self.shortestLongSide else {
            throw PanelMatchError.tooSmall(size)
        }
        let request = GenerateImageFeaturePrintRequest()
        let print = try await request.perform(on: try image(new, size))
        var found: [PanelCell: Double] = [:]
        for (cell, source) in old {
            try Task.checkCancellation()
            found[cell] = try print.distance(to: try await request.perform(on: try image(source, size)))
        }
        return found
    }

    private func source(_ source: CGImageSource?) throws -> CGImageSource {
        // Data that is no picture still gives a source, without a size.
        guard let source, Self.longSide(of: source) > 0 else {
            throw PanelMatchError.unreadable
        }
        return source
    }

    private func image(_ source: CGImageSource, _ size: Int) throws -> CGImage {
        guard let image = PanelPhotoImage.small(source, longSide: size) else {
            throw PanelMatchError.unreadable
        }
        return image
    }

    private static func longSide(of source: CGImageSource) -> Int {
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        return max(properties?[kCGImagePropertyPixelWidth] as? Int ?? 0, properties?[kCGImagePropertyPixelHeight] as? Int ?? 0)
    }
}
