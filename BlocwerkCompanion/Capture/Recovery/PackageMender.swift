import Foundation

/// Puts a package right that an older build recovered: builds up to 9 listed one frame more than a broken video holds,
/// and left the depth maps' names as they were when frames before them were left out. The server takes such a package,
/// but nothing can be computed from it.
///
/// A package that is right is not written to, so this may look at it again at every pass. At most the last few frames of
/// a video that was cut off go; if more would have to, something else is wrong and the package stays as it is.
struct PackageMender: Sendable {
    /// The older builds listed one too many.
    private static let mostLost = 3

    let package: PackageWriter
    /// Whether an upload of the scan has begun: the server keeps the manifest it was sent.
    let hasUpload: @Sendable (URL) -> Bool

    /// - Returns: whether the package was changed.
    func mend(_ manifest: CaptureManifest) async throws -> Bool {
        guard manifest.recovery != nil, !hasUpload(package.directory) else {
            return false
        }
        // Each frame is in a listed piece already: no piece is to be looked for.
        let rebuilder = SegmentRebuilder(
            package: package, saved: manifest.segments, pieceDuration: .infinity,
            framesPerSecond: manifest.video?.fps ?? 30, mostLost: Self.mostLost)
        let rebuilt = try await rebuilder.rebuild(manifest.frames.enumerated().map {
            IndexedFrame(index: $0.offset, frame: $0.element)
        })
        let frames = rebuilt.frames.map(\.frame)
        let depth = DepthRenumbering(manifest.depth, frames: frames)
        guard rebuilt.segments.flatMap(\.videos) == manifest.segments.flatMap(\.videos),
              frames.count != manifest.frames.count || depth.entries != manifest.depth
        else {
            return false
        }
        return try ManifestLock.hold {
            try write(segments: rebuilt.segments, frames: frames, depth: depth, over: manifest)
        }
    }

    private func write(
        segments: [CaptureSegment], frames: [FrameEntry], depth: DepthRenumbering, over read: CaptureManifest
    ) throws -> Bool {
        // Photos may have been added, or an upload begun, since it was read.
        guard var manifest = PackageRecovery.manifest(in: package), manifest.frames == read.frames,
              manifest.depth == read.depth, !hasUpload(package.directory)
        else {
            return false
        }
        manifest.recovery?.framesDropped += manifest.frames.count - frames.count
        manifest.segments = segments
        manifest.frames = frames
        manifest.depth = depth.entries
        manifest.files = files(of: manifest, renamed: depth.renamed)
        try RecoveryBackup.keepManifest(of: package)
        try depth.link(in: package)
        try package.write(CaptureManifest.encoder().encode(manifest), to: CaptureManifest.fileName)
        depth.removeOldNames(in: package)
        return true
    }

    /// The listed files without those no longer used. No content changed, so sizes and hashes stay.
    private func files(of manifest: CaptureManifest, renamed: [String: String]) -> [PackageFile] {
        let maps = Set(manifest.depth.flatMap { [$0.file, $0.confidenceFile] })
        return manifest.files.compactMap { file in
            var file = file
            file.name = renamed[file.name] ?? file.name
            let isMap = file.name.hasPrefix("depth/") || file.name.hasPrefix("confidence/")
            return !isMap || maps.contains(file.name) ? file : nil
        }
    }
}
