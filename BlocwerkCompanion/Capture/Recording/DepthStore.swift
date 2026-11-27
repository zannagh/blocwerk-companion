/// Writes the sampled depth and confidence maps of a package.
struct DepthStore: Sendable {
    let package: PackageWriter

    func store(_ sample: DepthSample, frame: Int) throws -> (DepthReference, [PackageFile]) {
        let name = "f" + String(format: "%06d", frame) + ".png"
        var files = [try package.write(GrayPNGEncoder.depth(sample.depth), to: "depth/\(name)")]
        if let plane = sample.confidence {
            files.append(try package.write(GrayPNGEncoder.confidence(plane), to: "confidence/\(name)"))
        }
        let reference = DepthReference(
            file: "depth/\(name)",
            confidence: sample.confidence == nil ? nil : "confidence/\(name)",
            width: sample.depth.width,
            height: sample.depth.height)
        return (reference, files)
    }
}
