import Foundation

/// Writes one capture package. All encoding, hashing and file I/O happens on this actor.
actor CaptureRecorder {
    static let videoName = "video/seg0-000.mov"

    nonisolated let directory: URL

    private let package: PackageWriter
    private var manifest: CaptureManifest
    private var output: RecordingOutput?
    private var depthFiles: [PackageFile] = []
    private var duration: TimeInterval = 0
    private var isClosed = false

    init(root: URL, manifest: CaptureManifest) {
        directory = root.appending(path: manifest.scanId.uuidString, directoryHint: .isDirectory)
        package = PackageWriter(directory: directory)
        self.manifest = manifest
    }

    var stats: RecordingStats {
        let streamed = package.size(Self.videoName) + Int64(output?.log.byteCount ?? 0)
        let stored = depthFiles.reduce(Int64(0)) { $0 + Int64($1.bytes) }
        return RecordingStats(
            frameCount: manifest.frameCount,
            depthFrameCount: manifest.depthFrameCount,
            droppedFrameCount: manifest.droppedFrameCount,
            duration: duration,
            byteCount: streamed + stored + package.size(CaptureManifest.fileName))
    }

    func noteDroppedFrames(_ count: Int) {
        manifest.droppedFrameCount += count
    }

    /// Appends one frame to the video and the frame log. The package directory appears with the
    /// first frame. A frame the encoder cannot take is counted and leaves no trace.
    func record(_ sample: FrameSample) throws {
        guard !isClosed else {
            return
        }
        let output = try output ?? open(with: sample)
        let videoTime = sample.timestamp - output.startTime
        guard try output.video.append(sample.image, at: videoTime) else {
            manifest.droppedFrameCount += 1
            return
        }
        let index = manifest.frameCount
        var depth: DepthReference?
        if let planes = sample.depth {
            let (reference, files) = try DepthStore(package: package).store(planes, frame: index)
            depth = reference
            depthFiles.append(contentsOf: files)
            manifest.depthFrameCount += 1
        }
        try output.log.append(FrameRecord(
            index: index, timestamp: sample.timestamp, videoTime: videoTime, segment: 0,
            pose: sample.pose, intrinsics: sample.intrinsics, exposure: sample.exposure,
            trackingState: sample.trackingState, depth: depth))
        manifest.frameCount += 1
        duration = videoTime
        extendSegment(to: sample.timestamp)
    }

    /// Closes the video, hashes the files and marks the manifest complete.
    func finish() async throws -> RecordingStats {
        guard !isClosed, let output else {
            isClosed = true
            return stats
        }
        isClosed = true
        try await output.video.finish()
        try output.log.close()
        manifest.files = try [
            package.describe(Self.videoName), package.describe(CaptureManifest.framesFileName),
        ] + depthFiles
        manifest.complete = true
        try writeManifest()
        return stats
    }

    private func open(with sample: FrameSample) throws -> RecordingOutput {
        try package.createDirectories(["video", "depth", "confidence"])
        let opened = RecordingOutput(
            video: try VideoWriter(
                url: package.url(Self.videoName),
                width: sample.image.width, height: sample.image.height),
            log: try FrameLog(url: package.url(CaptureManifest.framesFileName)),
            startTime: sample.timestamp)
        output = opened
        manifest.video = VideoInfo(
            file: Self.videoName, codec: "hevc",
            width: sample.image.width, height: sample.image.height)
        // An early manifest lets an interrupted recording still explain itself.
        try writeManifest()
        return opened
    }

    private func extendSegment(to timestamp: TimeInterval) {
        let start = manifest.segments.first?.start ?? timestamp
        manifest.segments = [CaptureSegment(id: 0, start: start, end: timestamp)]
    }

    private func writeManifest() throws {
        let data = try CaptureManifest.encoder().encode(manifest)
        try package.write(data, to: CaptureManifest.fileName)
    }
}
