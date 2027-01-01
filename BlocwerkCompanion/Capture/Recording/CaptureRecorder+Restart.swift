import Foundation

extension CaptureRecorder {
    /// Writes the frame. When the video has broken off, leaves the broken segment as it is on
    /// disk and lets a later frame start a new one.
    ///
    /// The package then counts as unfinished: the broken video ends before its last frames, and
    /// only `PackageRecovery` finds out where.
    func addOrRestart(_ sample: FrameSample) throws -> Bool {
        guard !restarts.isWaiting(at: sample.timestamp) else {
            droppedFrames += 1
            return false
        }
        do {
            return try add(sample)
        } catch RecordingError.videoFailed(let reason) {
            guard restarts.allow(at: sample.timestamp, lasted: openSegmentLength) else {
                throw RecordingError.videoFailed(reason)
            }
            failure = failure ?? RecordingError.videoFailed(reason).localizedDescription
            // The broken segment stays listed, also when its video never opened: its file name is used up.
            segment = nil
            refusals = nil
            plan = SegmentPlan(cameraLock: cameraLock)
            droppedFrames += 1
            videoBroke(reason)
            return false
        }
    }

    private var openSegmentLength: TimeInterval {
        segment.map { manifest.segments[$0.index].endTime - manifest.segments[$0.index].startTime } ?? 0
    }
}
