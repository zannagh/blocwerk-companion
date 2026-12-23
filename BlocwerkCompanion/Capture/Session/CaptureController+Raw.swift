import Foundation

extension CaptureController {
    /// Starts the package's raw streams with the recording, on the recorder's clock.
    func openRaw(for recorder: CaptureRecorder) {
        let raw = RawCapture(directory: recorder.directory, origin: recorder.origin)
        self.raw = raw
        processor.raw.withLock { $0 = raw }
        raw.start()
        guidanceLog = GuidanceLog()
        var started: [String: Any] = [
            "tracking": session.currentFrame.map { TrackingMessage.code(for: $0.camera.trackingState) } ?? "unknown",
        ]
        // ARKit's own light estimate, for the record only: it does not know the app's exposure.
        if let estimate = session.currentFrame?.lightEstimate {
            started["arkitAmbientIntensity"] = Double(estimate.ambientIntensity)
        }
        log("recordingStarted", started)
        if let state = session.currentFrame?.camera.trackingState {
            var fields: [String: Any] = ["state": TrackingMessage.code(for: state)]
            fields["reason"] = TrackingMessage.reason(for: state)
            log("tracking", fields)
        }
        log("thermalState", ["state": ProcessInfo.processInfo.thermalState.rawValue])
        processor.camera.logState()
        noteLowLight()
    }

    /// Once per capture, at Record or in the first half minute: when the light is too low even for the slowest setting the
    /// capture allows, a note says so; the climber closes it. Never a lasting banner.
    func noteLowLight() {
        guard !lowLightNoted, processor.camera.isLightLow else {
            return
        }
        lowLightNoted = true
        note = "Low light: the camera is at its slowest setting (1/250 s, ISO 1600). "
            + "More light gives sharper holds; until then move slowly."
        log("lowLightNote", ["shown": true])
    }

    func dismissNote() {
        guard note != nil else {
            return
        }
        note = nil
        log("noteDismissed")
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
