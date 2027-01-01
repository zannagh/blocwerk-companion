import Foundation

extension CaptureRecorder {
    /// How long the encoder may refuse every frame before the recording stops: far longer than a
    /// working one is ever busy, and short enough that little of the wall is filmed in vain.
    static let stallLimit: TimeInterval = 5
    /// Frames come many times a second. After this long without one, none were offered, and that
    /// time says nothing about the encoder.
    private static let offerGap: TimeInterval = 1

    func add(_ sample: FrameSample) throws -> Bool {
        let output = try currentPiece(for: sample)
        guard try output.video.isReady() else {
            droppedFrames += 1
            try noteRefusal(at: sample.timestamp)
            return false
        }
        refusals = nil
        let segmentID = manifest.segments[output.index].id
        let depth = try sample.depth.map {
            try DepthStore(package: package).store(
                $0, frame: manifest.frames.count, time: sample.timestamp, segment: segmentID)
        }
        do {
            try output.video.append(sample.image, at: sample.timestamp - output.pieceStart)
        } catch {
            package.remove(depth?.1 ?? [])
            throw error
        }
        let entry = FrameEntry(
            t: sample.timestamp, segment: segmentID, pose: sample.pose,
            intrinsics: FrameIntrinsics(sample.intrinsics), tracking: sample.tracking,
            camera: sample.camera?.sanitized)
        manifest.frames.append(entry)
        try? journal?.append(entry)
        if let depth {
            depthFiles.append(contentsOf: depth.1)
            manifest.depth.append(depth.0)
        }
        manifest.segments[output.index].endTime = sample.timestamp
        return true
    }

    /// Throws once frames have been refused for `stallLimit`, going by their own timestamps.
    private func noteRefusal(at time: TimeInterval) throws {
        guard let run = refusals, time - run.latest < Self.offerGap else {
            refusals = (time, time)
            return
        }
        refusals = (run.first, time)
        if time - run.first >= Self.stallLimit {
            throw RecordingError.videoStalled
        }
    }

    /// The open piece, a new segment when none is open, or the next piece once the current one
    /// is a minute long.
    private func currentPiece(for sample: FrameSample) throws -> SegmentOutput {
        guard let output = segment else {
            return try openSegment(with: sample)
        }
        guard sample.timestamp - output.pieceStart >= pieceDuration else {
            return output
        }
        close(output.video)
        return try openPiece(segment: output.index, with: sample)
    }

    private func openSegment(with sample: FrameSample) throws -> SegmentOutput {
        guard let plan else {
            throw RecordingError.paused
        }
        let isFirst = manifest.frames.isEmpty
        if isFirst {
            try package.createDirectories(["video", "depth", "confidence"])
            journal = try FrameJournal(url: package.url(FrameJournal.fileName))
            manifest.video = VideoFormat(
                width: sample.image.width, height: sample.image.height, fps: framesPerSecond)
            // With the flags: a lock that failed must not read as locked.
            manifest.exposureLock = ExposureLock(lock(for: plan, sample), at: sample.timestamp, withFlags: true)
        }
        let index = manifest.segments.count
        manifest.segments.append(CaptureSegment(
            id: index, startTime: sample.timestamp, endTime: sample.timestamp,
            exposureLock: ExposureLock(lock(for: plan, sample), at: sample.timestamp, withFlags: true)))
        self.plan = nil
        cameraLock = plan.cameraLock
        let opened = try openPiece(segment: index, with: sample)
        // An early manifest lets an interrupted recording still explain itself. Later
        // segments write theirs at the pause, off the actor.
        if isFirst {
            try writeManifest()
        }
        return opened
    }

    private func openPiece(segment index: Int, with sample: FrameSample) throws -> SegmentOutput {
        let name = Self.videoName(segment: manifest.segments[index].id, piece: manifest.segments[index].videos.count)
        let video = try makeVideo(package.url(name), sample.image.width, sample.image.height)
        manifest.segments[index].videos.append(VideoPiece(file: name, startTime: sample.timestamp))
        let opened = SegmentOutput(video: video, pieceStart: sample.timestamp, index: index)
        segment = opened
        return opened
    }

    /// The segment's lock, or the frame's settings marked as not locked: the server needs one.
    private func lock(for plan: SegmentPlan, _ sample: FrameSample) -> CameraLockInfo {
        plan.cameraLock ?? .unlocked(from: sample.camera)
    }
}
