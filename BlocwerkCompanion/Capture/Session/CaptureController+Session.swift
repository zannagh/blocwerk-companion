import ARKit
import UIKit

extension CaptureController {
    /// Starts or restarts the AR session. With a paused recording it tries to find the earlier
    /// origin again; otherwise it starts over with a new one.
    func startSession() {
        sessionRequest += 1
        errorMessage = nil
        if step == .paused {
            let configuration = CaptureConfiguration.make()
            configuration.initialWorldMap = worldMap
            session.run(configuration, options: worldMap == nil ? [] : [.resetTracking])
            watchRelocalization()
        } else {
            session.run(CaptureConfiguration.make(), options: [.resetTracking, .resetSceneReconstruction])
            newWorldFrame()
        }
        UIApplication.shared.isIdleTimerDisabled = true
        refreshStorage()
    }

    /// Pauses a recording first: the session cannot keep its origin while stopped.
    func pauseSession() async {
        sessionRequest += 1
        let request = sessionRequest
        await pauseRecording()
        // The screen may have come back while the segment was being closed.
        guard request == sessionRequest else {
            return
        }
        relocalizationWatch?.cancel()
        session.pause()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    /// The old origin is gone: the wall box has to be marked again in the new one.
    func newWorldFrame() {
        worldFrame += 1
        worldMap = nil
        isRelocalizing = false
        // Its points belong to the old origin, also after a finished capture.
        wallBox.reset()
        processor.coverage.setBox(nil)
    }

    private func watchRelocalization() {
        isRelocalizing = true
        relocalizationWatch?.cancel()
        relocalizationWatch = Task { [weak self] in
            try? await Task.sleep(for: .seconds(20))
            guard !Task.isCancelled else {
                return
            }
            self?.relocalizationFailed()
        }
    }

    func trackingChanged(to status: TrackingStatus) {
        tracking = status
        if isRelocalizing, status == .normal {
            isRelocalizing = false
            relocalizationWatch?.cancel()
        }
    }

    private func relocalizationFailed() {
        guard isRelocalizing else {
            return
        }
        session.run(CaptureConfiguration.make(), options: [.resetTracking, .resetSceneReconstruction])
        newWorldFrame()
        errorMessage = "The earlier position was not found. Mark the wall again: the next segment gets its own origin."
    }
}
