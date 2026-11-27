import Foundation

extension CaptureRecorder {
    func add(_ sample: FrameSample) throws -> Bool {
        let output = try currentPiece(for: sample)
        guard try output.video.isReady() else {
            droppedFrames += 1
            return false
        }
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
        manifest.frames.append(FrameEntry(
            t: sample.timestamp, segment: segmentID, pose: sample.pose,
            intrinsics: FrameIntrinsics(sample.intrinsics), tracking: sample.tracking,
            camera: sample.camera))
        if let depth {
            depthFiles.append(contentsOf: depth.1)
            manifest.depth.append(depth.0)
        }
        manifest.segments[output.index].endTime = sample.timestamp
        return true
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
        let video = output.video
        closingPieces.append(Task { try await video.finish() })
        let next = try openPiece(segment: output.index, with: sample)
        // The manifest on disk stays current a minute at a time.
        try writeManifest()
        return next
    }

    private func openSegment(with sample: FrameSample) throws -> SegmentOutput {
        guard let plan else {
            throw RecordingError.paused
        }
        if manifest.frames.isEmpty {
            try package.createDirectories(["video", "depth", "confidence"])
            manifest.video = VideoFormat(
                width: sample.image.width, height: sample.image.height, fps: framesPerSecond)
            manifest.exposureLock = plan.cameraLock.map { ExposureLock($0, at: sample.timestamp) }
        }
        let index = manifest.segments.count
        manifest.segments.append(CaptureSegment(
            id: index, startTime: sample.timestamp, endTime: sample.timestamp,
            exposureLock: plan.cameraLock.map { ExposureLock($0, at: sample.timestamp, withFlags: true) }))
        self.plan = nil
        let opened = try openPiece(segment: index, with: sample)
        // An early manifest lets an interrupted recording still explain itself.
        try writeManifest()
        return opened
    }

    private func openPiece(segment index: Int, with sample: FrameSample) throws -> SegmentOutput {
        let name = Self.videoName(segment: manifest.segments[index].id, piece: manifest.segments[index].videos.count)
        let video = try VideoWriter(
            url: package.url(name), width: sample.image.width, height: sample.image.height)
        manifest.segments[index].videos.append(VideoPiece(file: name, startTime: sample.timestamp))
        let opened = SegmentOutput(video: video, pieceStart: sample.timestamp, index: index)
        segment = opened
        return opened
    }
}
