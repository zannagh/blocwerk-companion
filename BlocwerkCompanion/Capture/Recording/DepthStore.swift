/// Writes the sampled depth and confidence maps of a package.
struct DepthStore: Sendable {
    let package: PackageWriter

    func store(_ sample: DepthSample, frame: Int, time: Double, segment: Int) throws -> (DepthEntry, [PackageFile]) {
        let name = "f" + String(format: "%06d", frame) + ".png"
        var files = [try package.write(GrayPNGEncoder.depth(sample.depth), to: "depth/\(name)")]
        if let plane = sample.confidence {
            do {
                let data = try GrayPNGEncoder.confidence(plane)
                files.append(try package.write(data, to: "confidence/\(name)"))
            } catch {
                package.remove(files)
                throw error
            }
        }
        let entry = DepthEntry(
            t: time, segment: segment, file: "depth/\(name)",
            confidenceFile: sample.confidence == nil ? nil : "confidence/\(name)",
            width: sample.depth.width, height: sample.depth.height)
        return (entry, files)
    }
}
