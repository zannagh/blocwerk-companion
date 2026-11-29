import Foundation
import ImageIO

/// Lists the depth maps of an interrupted package: `depth/fNNNNNN.png` with its
/// `confidence/fNNNNNN.png`, where NNNNNN is the frame's line in the journal.
struct DepthRebuilder: Sendable {
    let package: PackageWriter

    /// Entries for the kept frames whose depth and confidence maps can both be read; other maps
    /// stay on disk, unlisted.
    func entries(for frames: [IndexedFrame]) -> [DepthEntry] {
        let byIndex = Dictionary(frames.map { ($0.index, $0.frame) }, uniquingKeysWith: { first, _ in first })
        let names = (try? FileManager.default.contentsOfDirectory(atPath: package.url("depth").path)) ?? []
        return names.compactMap { name -> (Int, DepthEntry)? in
            guard let index = Self.frameIndex(name), let frame = byIndex[index],
                  let size = imageSize("depth/\(name)"), imageSize("confidence/\(name)") != nil
            else {
                return nil
            }
            let entry = DepthEntry(
                t: frame.t, segment: frame.segment, file: "depth/\(name)", confidenceFile: "confidence/\(name)",
                width: size.width, height: size.height)
            return (index, entry)
        }
        .sorted { $0.0 < $1.0 }
        .map(\.1)
    }

    /// 12 of `f000012.png`.
    static func frameIndex(_ name: String) -> Int? {
        guard name.hasPrefix("f"), name.hasSuffix(".png") else {
            return nil
        }
        return Int(name.dropFirst().dropLast(4))
    }

    /// From the PNG header, without decoding the pixels.
    private func imageSize(_ name: String) -> (width: Int, height: Int)? {
        guard let source = CGImageSourceCreateWithURL(package.url(name) as CFURL, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int
        else {
            return nil
        }
        return (width, height)
    }
}
