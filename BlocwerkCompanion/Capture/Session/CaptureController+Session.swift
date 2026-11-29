import ARKit
import UIKit

extension CaptureController {
    /// Starts or restarts the AR session. With a paused recording it tries to find the earlier
    /// origin again from the saved world map; without one the capture is saved as it is and a
    /// new one starts.
    func startSession() {
        sessionRequest += 1
        errorMessage = nil
        if step == .paused, let worldMap {
            let configuration = CaptureConfiguration.make()
            configuration.initialWorldMap = worldMap
            session.run(configuration, options: [.resetTracking])
            processor.camera.prepare(newSession: false)
            log("sessionRun", ["mode": "relocalizeFromWorldMap", "resetTracking": true])
            meshArchive.resumeRebuildsMesh()
            // Coverage keeps what was meshed before, and takes in no new mesh until ARKit has found
            // the old origin: the two must not mix.
            processor.coverage.retain(meshArchive.retained, holdingNewMesh: true)
            watchRelocalization()
        } else if step == .paused {
            log("relocalizationImpossible", ["reason": "no world map was saved at the pause"])
            isRelocalizing = true
            Task { await relocalizationFailed() }
        } else {
            session.run(CaptureConfiguration.make(), options: [.resetTracking, .resetSceneReconstruction])
            processor.camera.prepare(newSession: true)
            newWorldFrame()
        }
        UIApplication.shared.isIdleTimerDisabled = true
        refreshStorage()
    }

    /// Pauses a recording first: the session cannot keep its origin while stopped.
    func pauseSession() async {
        sessionRequest += 1
        let request = sessionRequest
        log("appLeftCapture")
        await pauseRecording()
        // The screen may have come back while the segment was being closed.
        guard request == sessionRequest else {
            return
        }
        relocalizationWatch?.cancel()
        isRelocalizing = false
        session.pause()
        log("sessionPaused")
        UIApplication.shared.isIdleTimerDisabled = false
    }

    /// The old origin is gone, and with it the mesh and the coverage. A package keeps one
    /// origin; a paused one is closed before this (see `relocalizationFailed`).
    func newWorldFrame() {
        worldFrame += 1
        worldMap = nil
        isRelocalizing = false
        processor.coverage.reset(keepingMesh: false)
    }

    /// Waits 20 s for ARKit to report that it found the old origin.
    func watchRelocalization() {
        log("relocalizationStarted")
        isRelocalizing = true
        sawRelocalizing = false
        relocalizationWatch?.cancel()
        relocalizationWatch = Task { [weak self] in
            try? await Task.sleep(for: .seconds(20))
            guard !Task.isCancelled else {
                return
            }
            await self?.relocalizationFailed()
        }
    }

    /// Relocalised only on evidence: ARKit reported relocalising and then normal tracking.
    func trackingChanged(to status: TrackingStatus) {
        tracking = status
        guard isRelocalizing else {
            return
        }
        if status == .relocalizing {
            sawRelocalizing = true
        } else if status == .normal, sawRelocalizing {
            isRelocalizing = false
            relocalizationWatch?.cancel()
            log("relocalized")
            // Back in the old origin: ARKit's mesh is the truth again.
            processor.coverage.retain(nil, holdingNewMesh: false)
        }
    }

    /// After 20 s without the old origin the paused capture is saved as it is (its mesh from the
    /// pause, its wall box and coverage), so Resume never stays disabled and the package keeps one
    /// origin. A new capture starts in a fresh session.
    func relocalizationFailed() async {
        guard isRelocalizing else {
            return
        }
        isRelocalizing = false
        log("relocalizationFailed", ["afterSeconds": 20])
        errorMessage = "The earlier position was not found, so the capture was saved as it is. Start a new one for the rest of the wall."
        await finishRecording()
        session.run(CaptureConfiguration.make(), options: [.resetTracking, .resetSceneReconstruction])
        processor.camera.prepare(newSession: true)
        newWorldFrame()
    }
}
