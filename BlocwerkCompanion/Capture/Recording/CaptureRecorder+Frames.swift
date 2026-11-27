import Foundation

extension CaptureRecorder {
    func add(_ sample: FrameSample) throws -> Bool {
        let log = try log ?? openLog()
        let output = try segment ?? openSegment(with: sample)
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
            index: index, timestamp: sample.timestamp, videoTime: videoTime,
            segment: manifest.segments[output.index].id,
            pose: sample.pose, intrinsics: sample.intrinsics, exposure: sample.exposure,
            camera: sample.camera, trackingState: sample.trackingState, depth: depth?.0)
        do {
            try write(record, image: sample.image, to: output, log: log)
        } catch {
            package.remove(depth?.1 ?? [])
            throw error
        }
        if let depth {
            depthFiles.append(contentsOf: depth.1)
            manifest.depthFrameCount += 1
        }
        manifest.frameCount += 1
        manifest.segments[output.index].end = sample.timestamp
        manifest.segments[output.index].frameCount += 1
        return true
    }

    /// The log line goes first, so the video never holds a frame without one. It is taken back
    /// if the video then refuses the frame.
    private func write(
        _ record: FrameRecord, image: CameraImage, to output: SegmentOutput, log: FrameLog
    ) throws {
        let mark = log.byteCount
        try log.append(record)
        do {
            try output.video.append(image, at: record.videoTime)
        } catch {
            try? log.truncate(to: mark)
            throw error
        }
    }

    private func openLog() throws -> FrameLog {
        try package.createDirectories(["video", "depth", "confidence"])
        let opened = try FrameLog(url: package.url(CaptureManifest.framesFileName))
        log = opened
        return opened
    }

    private func openSegment(with sample: FrameSample) throws -> SegmentOutput {
        guard let plan else {
            throw RecordingError.paused
        }
        let id = manifest.segments.count
        let name = Self.videoName(segment: id)
        let video = try VideoWriter(
            url: package.url(name), width: sample.image.width, height: sample.image.height)
        manifest.segments.append(CaptureSegment(
            id: id, worldFrame: plan.worldFrame, start: sample.timestamp, end: sample.timestamp,
            video: VideoInfo(
                file: name, codec: "hevc", width: sample.image.width, height: sample.image.height,
                timeOffset: sample.timestamp),
            cameraLock: plan.cameraLock))
        let opened = SegmentOutput(video: video, startTime: sample.timestamp, index: id)
        segment = opened
        self.plan = nil
        // An early manifest lets an interrupted recording still explain itself.
        try writeManifest()
        return opened
    }
}
