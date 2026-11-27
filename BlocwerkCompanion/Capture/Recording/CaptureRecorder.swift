import Foundation

/// Writes one capture package. All encoding, hashing and file I/O happens on this actor.
actor CaptureRecorder: FrameRecording {
    static let videoName = "video/seg0-000.mov"

    nonisolated let directory: URL

    private let package: PackageWriter
    private var manifest: CaptureManifest
    private var output: RecordingOutput?
    private var depthFiles: [PackageFile] = []
    private var duration: TimeInterval = 0
    private var isClosed = false
    /// Why recording a frame failed. Such a package is not complete.
    private var failure: String?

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

    /// Appends one frame to the frame log and the video. The package directory appears with the
    /// first frame. A frame the encoder cannot take is counted and leaves no trace.
    /// - Returns: whether the frame, with its depth, is in the package.
    @discardableResult
    func record(_ sample: FrameSample) throws -> Bool {
        guard !isClosed else {
            return false
        }
        do {
            return try add(sample)
        } catch {
            failure = failure ?? error.localizedDescription
            throw error
        }
    }

    /// Closes the video, hashes the files and writes the final manifest. After a failure, or when
    /// the task is cancelled, what was written is kept and the manifest says `complete: false`.
    func finish() async throws -> RecordingStats {
        guard !isClosed, let output else {
            isClosed = true
            return stats
        }
        isClosed = true
        var problem: (any Error)?
        do {
            try output.log.close()
            // The counts are on disk even if the app is suspended before the end.
            try writeManifest()
        } catch {
            problem = error
        }
        do {
            try await output.video.finish()
        } catch {
            problem = error
        }
        do {
            manifest.files = try describeFiles()
        } catch is CancellationError {
            problem = problem ?? RecordingError.outOfTimeToClose
        } catch {
            problem = problem ?? error
        }
        manifest.error = failure ?? problem?.localizedDescription
        manifest.complete = manifest.error == nil
        try writeManifest()
        if let problem {
            throw problem
        }
        return stats
    }

    private func add(_ sample: FrameSample) throws -> Bool {
        let output = try output ?? open(with: sample)
        guard try output.video.isReady() else {
            manifest.droppedFrameCount += 1
            return false
        }
        let index = manifest.frameCount
        let videoTime = sample.timestamp - output.startTime
        let depth = try sample.depth.map {
            try DepthStore(package: package).store($0, frame: index)
        }
        let record = FrameRecord(
            index: index, timestamp: sample.timestamp, videoTime: videoTime, segment: 0,
            pose: sample.pose, intrinsics: sample.intrinsics, exposure: sample.exposure,
            camera: sample.camera, trackingState: sample.trackingState, depth: depth?.0)
        do {
            try write(record, image: sample.image, to: output)
        } catch {
            package.remove(depth?.1 ?? [])
            throw error
        }
        if let depth {
            depthFiles.append(contentsOf: depth.1)
            manifest.depthFrameCount += 1
        }
        manifest.frameCount += 1
        duration = videoTime
        extendSegment(to: sample.timestamp)
        return true
    }

    /// The log line goes first, so the video never holds a frame without one. It is taken back
    /// if the video then refuses the frame.
    private func write(_ record: FrameRecord, image: CameraImage, to output: RecordingOutput) throws {
        let mark = output.log.byteCount
        try output.log.append(record)
        do {
            try output.video.append(image, at: record.videoTime)
        } catch {
            try? output.log.truncate(to: mark)
            throw error
        }
    }

    private func describeFiles() throws -> [PackageFile] {
        try [
            package.describe(Self.videoName), package.describe(CaptureManifest.framesFileName),
        ] + depthFiles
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
