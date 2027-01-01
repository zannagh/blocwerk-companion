import Foundation

/// Finalises packages whose recording never closed, because the app ended while recording or
/// paused. The early manifest (written at the first frame and at each pause) and the frame
/// journal give the frames; the files on disk give the videos and depth maps. The mesh is only
/// saved at Finish, so such a package says it is missing.
///
/// Only the last seconds of a video that was cut off are given up. When the files do not fit the frames in another way
/// (`SegmentRebuilder.Unexplained`), the package stays as it is, and the next pass tries again. The lists from before
/// stay beside the package (`RecoveryBackup`).
///
/// Never touches a package a recorder may still write to (`OpenPackages`), one without a manifest
/// (it never got a frame), one without frames, or a complete one, unless an older build recovered it
/// wrongly (`PackageMender`).
struct PackageRecovery: Sendable {
    var root = PackageStore.defaultRoot
    var openPackages = OpenPackages.shared
    /// The recorder's piece length.
    var pieceDuration: TimeInterval = 60
    /// Whether an upload of the package in this folder has begun.
    var hasUpload: @Sendable (URL) -> Bool = { folder in
        FileScanUploadStore().load().contains { $0.folderName == folder.lastPathComponent }
    }

    /// Single-flight (`RecoveryFlights`): during a pass over the same folder, waits for it.
    /// - Returns: the packages that were finalised or mended.
    func recoverAll() async -> [URL] {
        await RecoveryFlights.shared.run(root) { await recoverEach() }
    }

    /// Finalises only this package, which the caller still holds open (`OpenPackages`), so that no pass takes it
    /// meanwhile.
    @concurrent
    func recoverOpen(_ directory: URL) async -> Bool {
        var recovery = self
        recovery.openPackages = OpenPackages()
        return (try? await recovery.recover(directory)) == true
    }

    /// For an upload about to start: an old package that is wrong is put right first. Nothing of it is being sent.
    @concurrent
    static func mendBeforeUpload(_ directory: URL) async {
        let package = PackageWriter(directory: directory)
        if let manifest = manifest(in: package), manifest.isComplete {
            _ = try? await PackageMender(package: package, hasUpload: { _ in false }).mend(manifest)
        }
    }

    /// Off the main actor: hashing walks the whole package.
    @concurrent
    private func recoverEach() async -> [URL] {
        let directories = (try? FileManager.default.contentsOfDirectory(
            at: root, includingPropertiesForKeys: [.isDirectoryKey])) ?? []
        var recovered: [URL] = []
        for directory in directories where Self.isDirectory(directory) {
            if (try? await recover(directory)) == true {
                recovered.append(directory)
            }
        }
        return recovered
    }

    /// - Returns: false when the package is left as it is.
    private func recover(_ directory: URL) async throws -> Bool {
        let package = PackageWriter(directory: directory)
        guard !openPackages.contains(directory),
              var manifest = Self.manifest(in: package)
        else {
            return false
        }
        guard !manifest.isComplete else {
            return try await PackageMender(package: package, hasUpload: hasUpload).mend(manifest)
        }
        let journal = JournalReader.frames(at: package.url(FrameJournal.fileName))
        let lines = journal ?? manifest.frames.map(Optional.some)
        let frames = lines.enumerated().compactMap { line in
            line.element.map { IndexedFrame(index: line.offset, frame: $0) }
        }
        let rebuilder = SegmentRebuilder(
            package: package, saved: manifest.segments, pieceDuration: pieceDuration,
            framesPerSecond: manifest.video?.fps ?? 30)
        let rebuilt = try await rebuilder.rebuild(frames)
        guard !rebuilt.frames.isEmpty, !openPackages.contains(directory) else {
            return false
        }
        manifest.segments = rebuilt.segments
        manifest.frames = rebuilt.frames.map(\.frame)
        let depth = DepthRenumbering(
            DepthRebuilder(package: package).entries(for: rebuilt.frames), frames: manifest.frames)
        try depth.link(in: package)
        manifest.depth = depth.entries
        try describeFiles(of: &manifest, in: package)
        manifest.recovery = RecoveryInfo(
            recoveredAt: Date(), meshMissing: manifest.mesh == nil,
            framesFromJournal: frames.count, framesDropped: frames.count - rebuilt.frames.count)
        try RecoveryBackup.keepManifest(of: package)
        try package.write(CaptureManifest.encoder().encode(manifest), to: CaptureManifest.fileName)
        depth.removeOldNames(in: package)
        RecoveryBackup.keepJournal(of: package)
        return true
    }

    /// Hashes the listed videos and depth maps, the mesh if Finish got as far as saving it, and
    /// the raw streams.
    private func describeFiles(of manifest: inout CaptureManifest, in package: PackageWriter) throws {
        var names = manifest.segments.flatMap(\.videos).map(\.file)
        names += manifest.depth.flatMap { [$0.file, $0.confidenceFile] }
        if package.size(CaptureRecorder.meshName) > 0 {
            manifest.mesh = MeshFile(file: CaptureRecorder.meshName)
            names.append(CaptureRecorder.meshName)
        } else {
            manifest.mesh = nil
        }
        manifest.files = try names.map(package.describe)
        let raw = try RawCapture.fileNames.filter { package.size($0) > 0 }.map(package.describe)
        manifest.rawFiles = raw.isEmpty ? nil : raw
    }

    private static func isDirectory(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true
    }

    static func manifest(in package: PackageWriter) -> CaptureManifest? {
        guard let data = try? Data(contentsOf: package.url(CaptureManifest.fileName)) else {
            return nil
        }
        return try? CaptureManifest.decoder().decode(CaptureManifest.self, from: data)
    }
}
