import Foundation

extension CaptureController {
    /// Starts the package's raw streams with the recording.
    func openRaw(in directory: URL) {
        let raw = RawCapture(directory: directory)
        self.raw = raw
        processor.raw.withLock { $0 = raw }
        raw.start()
        log("recordingStarted", ["tracking": session.currentFrame.map { TrackingMessage.code(for: $0.camera.trackingState) } ?? "unknown"])
        if let state = session.currentFrame?.camera.trackingState {
            var fields: [String: Any] = ["state": TrackingMessage.code(for: state)]
            fields["reason"] = TrackingMessage.reason(for: state)
            log("tracking", fields)
        }
        log("thermalState", ["state": ProcessInfo.processInfo.thermalState.rawValue])
        processor.camera.logState()
    }

    /// Ends the raw streams. A recording without a single frame leaves no package: the folder
    /// the raw files opened is removed.
    func closeRaw(of recorder: CaptureRecorder, keeping: Bool) {
        processor.raw.withLock { $0 = nil }
        raw?.close()
        raw = nil
        if !keeping {
            try? FileManager.default.removeItem(at: recorder.directory)
        }
    }
}
