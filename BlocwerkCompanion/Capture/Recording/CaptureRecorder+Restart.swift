import Foundation

extension CaptureRecorder {
    /// Writes the frame. When the video has broken off, leaves the broken segment as it is on
    /// disk and lets a later frame start a new one.
    ///
    /// The broken video ends before its last frames; `completeBroken` finds out where.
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
            hasBrokenVideo = true
            // The broken segment stays listed, also when its video never opened: its file name is used up.
            segment = nil
            refusals = nil
            plan = SegmentPlan(cameraLock: cameraLock)
            droppedFrames += 1
            videoBroke(reason)
            return false
        }
    }

    /// After the last manifest is written: leaves out the frames a broken video lost and completes the package, as for
    /// a recording the app never closed. If it does not get that far, the list of saved scans does it.
    func completeBroken() async {
        OpenPackages.shared.close(directory)
        let recovery = PackageRecovery(root: directory.deletingLastPathComponent(), pieceDuration: pieceDuration)
        // A pass that was running already may have looked at this package while it was open.
        for _ in 0..<2 where !manifest.isComplete {
            _ = await recovery.recoverAll()
            manifest = PackageRecovery.manifest(in: package) ?? manifest
        }
    }

    private var openSegmentLength: TimeInterval {
        segment.map { manifest.segments[$0.index].endTime - manifest.segments[$0.index].startTime } ?? 0
    }
}
