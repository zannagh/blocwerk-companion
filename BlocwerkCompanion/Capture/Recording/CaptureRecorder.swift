import Foundation

/// Writes one capture package. All encoding, hashing and file I/O happens on this actor.
///
/// A package holds one or more segments: pausing closes the segment's video, resuming starts a
/// new segment. Each segment's video is cut into pieces of about a minute (the server takes at
/// most 1 GiB per file). Frames and depth maps are listed in the manifest.
actor CaptureRecorder: FrameRecording {
    static let videoName = videoName(segment: 0, piece: 0)
    static let meshName = "mesh/arkit.ply"
    /// Seconds a video piece may take to close. It is written while recording, so little is left to do.
    static let closingLimit = 30

    static func videoName(segment: Int, piece: Int) -> String {
        "video/seg\(segment)-" + String(format: "%03d", piece) + ".mov"
    }

    nonisolated let directory: URL
    /// Seconds per video piece.
    let pieceDuration: TimeInterval
    let framesPerSecond: Int
    /// Opens the encoder of one video piece: file, width, height.
    let makeVideo: @Sendable (URL, Int, Int) throws -> any VideoEncoding
    /// Seconds each piece gets to close; tests shorten it.
    let closingLimit: Int
    /// The session time of the recording's start. The package counts from it.
    let origin: TimeInterval

    let package: PackageWriter
    var manifest: CaptureManifest
    var segment: SegmentOutput?
    var journal: FrameJournal?
    /// Pieces whose video is still being closed. Each stays here until somebody has waited for it.
    var closingPieces: [Task<Void, any Error>] = []
    /// The first piece that could not be closed, noted as soon as it happened.
    var closingError: (any Error)?
    /// The first and the latest of the frames the encoder refused one after the other.
    var refusals: (first: TimeInterval, latest: TimeInterval)?
    /// How often the video broke off and the recording went on.
    var restarts = VideoRestarts()
    /// The latest segment's settings, for the one that follows a broken video.
    var cameraLock: CameraLockInfo?
    /// Called each time the video breaks off and the recording goes on.
    let videoBroke: @Sendable (VideoFailure) -> Void
    /// Set while frames are taken; nil while paused.
    var plan: SegmentPlan?
    var depthFiles: [PackageFile] = []
    var extraFiles: [PackageFile] = []
    var droppedFrames = 0
    var isClosed = false
    /// Set when a video broke off and the recording went on: which of its last frames are on disk is found out at the
    /// end.
    var hasBrokenVideo = false
    /// Why recording a frame failed. Such a package is not complete.
    var failure: String?

    init(
        root: URL, manifest: CaptureManifest, firstSegment: SegmentPlan = SegmentPlan(),
        framesPerSecond: Int = 30, pieceDuration: TimeInterval = 60, origin: TimeInterval = 0,
        closingLimit: Int = CaptureRecorder.closingLimit,
        makeVideo: @escaping @Sendable (URL, Int, Int) throws -> any VideoEncoding = {
            try VideoWriter(url: $0, width: $1, height: $2)
        },
        videoBroke: @escaping @Sendable (VideoFailure) -> Void = { _ in }
    ) {
        directory = root.appending(path: manifest.scanId.uuidString, directoryHint: .isDirectory)
        package = PackageWriter(directory: directory)
        self.manifest = manifest
        self.framesPerSecond = framesPerSecond
        self.pieceDuration = pieceDuration
        self.origin = origin
        self.closingLimit = closingLimit
        self.makeVideo = makeVideo
        self.videoBroke = videoBroke
        plan = firstSegment
        OpenPackages.shared.open(directory)
    }

    deinit {
        OpenPackages.shared.close(directory)
    }

    var stats: RecordingStats {
        let videos = manifest.segments.flatMap(\.videos).reduce(Int64(0)) { $0 + package.size($1.file) }
        let stored = (depthFiles + extraFiles).reduce(Int64(0)) { $0 + Int64($1.bytes) }
        return RecordingStats(
            frameCount: manifest.frames.count,
            depthFrameCount: manifest.depth.count,
            droppedFrameCount: droppedFrames,
            duration: manifest.segments.reduce(0) { $0 + ($1.endTime - $1.startTime) },
            byteCount: videos + stored + package.size(CaptureManifest.fileName),
            segmentCount: manifest.segments.count)
    }

    var isPaused: Bool {
        plan == nil
    }

    /// Whether the video encoder takes a frame now; a feed that is not real time (the mock scan)
    /// waits for it instead of dropping frames.
    var isReadyForFrame: Bool {
        guard let segment else {
            return true
        }
        return (try? segment.video.isReady()) ?? true
    }

    func noteDroppedFrames(_ count: Int) {
        droppedFrames += count
    }

    func setReferencePlane(_ plane: ReferencePlane?) {
        manifest.referencePlane = plane
    }

    func setCoverage(_ report: CoverageReport?) {
        manifest.coverage = report
    }

    func setRawFiles(_ files: [PackageFile]) {
        manifest.rawFiles = files.isEmpty ? nil : files
    }

    /// Appends one frame to the segment's video and the manifest. The package directory
    /// appears with the first frame. A frame the encoder cannot take is counted and leaves no
    /// trace.
    /// - Returns: whether the frame, with its depth, is in the package.
    @discardableResult
    func record(_ sample: FrameSample) throws -> Bool {
        guard !isClosed, plan != nil || segment != nil else {
            return false
        }
        var sample = sample
        sample.timestamp -= origin
        do {
            if let closingError {
                throw closingError
            }
            return try addOrRestart(sample)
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
            try await saveManifestUnlessClosed()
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
