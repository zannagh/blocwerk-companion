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
        isRelocalizing = false
        session.pause()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    /// The old origin is gone: the wall box has to be marked again in the new one. A package
    /// keeps one origin; a paused one is closed before this (see `relocalizationFailed`).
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
            await self?.relocalizationFailed()
        }
    }

    func trackingChanged(to status: TrackingStatus) {
        tracking = status
        if isRelocalizing, status == .normal {
            isRelocalizing = false
            relocalizationWatch?.cancel()
        }
    }

    /// After 20 s without the old origin the paused capture is saved as it is (its mesh from the
    /// pause, its wall box and coverage), so Resume never stays disabled and the package keeps one
    /// origin. A new capture starts in a fresh session.
    private func relocalizationFailed() async {
        guard isRelocalizing else {
            return
        }
        isRelocalizing = false
        errorMessage = "The earlier position was not found, so the capture was saved as it is. Start a new one for the rest of the wall."
        await finishRecording()
        session.run(CaptureConfiguration.make(), options: [.resetTracking, .resetSceneReconstruction])
        newWorldFrame()
    }
}
