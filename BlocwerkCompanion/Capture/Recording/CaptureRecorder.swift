import Foundation

/// Writes one capture package. All encoding, hashing and file I/O happens on this actor.
///
/// A package holds one or more segments: pausing closes the segment's video, resuming starts a
/// new segment with its own video file. The frame log and depth maps are shared.
actor CaptureRecorder: FrameRecording {
    static let videoName = videoName(segment: 0)
    static let meshName = "mesh/arkit.ply"

    static func videoName(segment: Int) -> String {
        "video/seg\(segment)-000.mov"
    }

    nonisolated let directory: URL

    let package: PackageWriter
    var manifest: CaptureManifest
    var log: FrameLog?
    var segment: SegmentOutput?
    /// Set while frames are taken; nil while paused.
    var plan: SegmentPlan?
    var depthFiles: [PackageFile] = []
    var extraFiles: [PackageFile] = []
    var isClosed = false
    /// Why recording a frame failed. Such a package is not complete.
    var failure: String?

    init(root: URL, manifest: CaptureManifest, firstSegment: SegmentPlan = SegmentPlan(worldFrame: 0)) {
        directory = root.appending(path: manifest.scanId.uuidString, directoryHint: .isDirectory)
        package = PackageWriter(directory: directory)
        self.manifest = manifest
        plan = firstSegment
    }

    var stats: RecordingStats {
        let videos = manifest.segments.compactMap(\.video).reduce(Int64(0)) { $0 + package.size($1.file) }
        let stored = (depthFiles + extraFiles).reduce(Int64(0)) { $0 + Int64($1.bytes) }
        let duration = manifest.segments.reduce(0) { $0 + ($1.end - $1.start) }
        return RecordingStats(
            frameCount: manifest.frameCount,
            depthFrameCount: manifest.depthFrameCount,
            droppedFrameCount: manifest.droppedFrameCount,
            duration: duration,
            byteCount: videos + Int64(log?.byteCount ?? 0) + stored + package.size(CaptureManifest.fileName),
            segmentCount: manifest.segments.count)
    }

    var isPaused: Bool {
        plan == nil
    }

    func noteDroppedFrames(_ count: Int) {
        manifest.droppedFrameCount += count
    }

    func setWallBox(_ record: WallBoxRecord?) {
        manifest.wallBox = record
    }

    func setCoverage(_ record: CoverageRecord?) {
        manifest.coverage = record
    }

    /// Appends one frame to the frame log and the segment's video. The package directory appears
    /// with the first frame. A frame the encoder cannot take is counted and leaves no trace.
    /// - Returns: whether the frame, with its depth, is in the package.
    @discardableResult
    func record(_ sample: FrameSample) throws -> Bool {
        guard !isClosed, plan != nil || segment != nil else {
            return false
        }
        do {
            return try add(sample)
        } catch {
            failure = failure ?? error.localizedDescription
            throw error
        }
    }

    /// Closes the current segment's video. Frames are refused until `resume`.
    func pause() async throws {
        plan = nil
        try await closeSegment()
        if failure == nil, !manifest.segments.isEmpty {
            try writeManifest()
        }
    }

    /// The next frame starts a new segment.
    func resume(_ next: SegmentPlan) {
        guard !isClosed, segment == nil else {
            return
        }
        plan = next
    }
}
