import Foundation

/// Writes the sampled depth and confidence maps of a package.
struct DepthStore: Sendable {
    let package: PackageWriter

    /// The server needs a confidence map with every depth map. When ARKit gives none, the map
    /// says "medium" everywhere.
    func store(_ sample: DepthSample, frame: Int, time: Double, segment: Int) throws -> (DepthEntry, [PackageFile]) {
        let name = "f" + String(format: "%06d", frame) + ".png"
        var files = [try package.write(GrayPNGEncoder.depth(sample.depth), to: "depth/\(name)")]
        let confidence = sample.confidence ?? PlaneData(
            width: sample.depth.width, height: sample.depth.height, format: .uint8Confidence,
            bytes: Data(repeating: 1, count: sample.depth.width * sample.depth.height))
        do {
            files.append(try package.write(GrayPNGEncoder.confidence(confidence), to: "confidence/\(name)"))
        } catch {
            package.remove(files)
            throw error
        }
        let entry = DepthEntry(
            t: time, segment: segment, file: "depth/\(name)", confidenceFile: "confidence/\(name)",
            width: sample.depth.width, height: sample.depth.height)
        return (entry, files)
    }
}
