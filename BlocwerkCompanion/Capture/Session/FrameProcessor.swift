import ARKit
import Synchronization

/// Receives AR frames on its own queue, feeds them to the recording pipeline and passes some
/// to the coverage helper.
final class FrameProcessor: NSObject, ARSessionDelegate, Sendable {
    let queue = DispatchQueue(label: "me.zannagh.blocwerk.ios.frames", qos: .userInitiated)
    let events: AsyncStream<CaptureEvent>
    let coverage: CoverageEngine
    /// The camera's focus, exposure and white balance.
    let camera = CameraControl()

    private let continuation: AsyncStream<CaptureEvent>.Continuation
    private let active = Mutex<ActiveRecording?>(nil)
    private let timing = Mutex(CoverageTiming())
    /// The package's raw streams, from Record to Finish.
    let raw = Mutex<RawCapture?>(nil)
    /// Session time of the latest frame; anchor callbacks carry none.
    private let lastFrameTime = Mutex<TimeInterval>(0)
    private let wallMask: LatestWallMask
    private let meterClock = Mutex(OverlayClock())

    override init() {
        let (events, continuation) = AsyncStream.makeStream(of: CaptureEvent.self)
        self.events = events
        self.continuation = continuation
        let mask = LatestWallMask()
        wallMask = mask
        coverage = CoverageEngine { update in
            mask.set(update.wallMask)
            continuation.yield(.coverage(update))
        }
        super.init()
        camera.setLog { [weak self] name, fields in
            self?.logEvent(name, fields)
        }
    }

    func start(_ recorder: CaptureRecorder) {
        let pipeline = FramePipeline(
            recorder: recorder,
            depthHandled: { [weak self] time, written in
                self?.active.withLock { $0?.depthSampler.markHandled(at: time, written: written) }
            },
            report: { [continuation] event in
                continuation.yield(event)
            })
        active.withLock { $0 = ActiveRecording(pipeline: pipeline) }
    }

    func report(_ event: CaptureEvent) {
        continuation.yield(event)
    }

    /// Stops taking frames and waits for the queued ones to be written.
    func stop() async {
        let finished = active.withLock { state in
            let recording = state
            state = nil
            return recording
        }
        guard let finished else {
            return
        }
        await finished.pipeline.drain()
        await finished.pipeline.recorder.noteDroppedFrames(finished.droppedFrames)
    }

    func session(_ session: ARSession, didUpdate frame: ARFrame) {
        guard ThermalPolicy(ProcessInfo.processInfo.thermalState) != .stop else {
            return
        }
        lastFrameTime.withLock { $0 = frame.timestamp }
        record(frame)
        meter(frame)
        let (frameDue, meshDue) = timing.withLock {
            ($0.frameDue(at: frame.timestamp), $0.meshDue(at: frame.timestamp))
        }
        if meshDue {
            coverage.submitMesh(MeshAnchors(frame.anchors))
        }
        if frameDue, case .normal = frame.camera.trackingState {
            coverage.submit(CoverageFrameFactory.make(from: frame))
        }
    }

    /// Five times a second: how bright the wall is, for the exposure.
    private func meter(_ frame: ARFrame) {
        guard meterClock.withLock({ $0.isDue(at: frame.timestamp, interval: ExposurePolicy.meterInterval) }),
              let luma = WallMeter.luma(of: frame.capturedImage, mask: wallMask.get())
        else {
            return
        }
        camera.meter(luma: luma, at: frame.timestamp)
    }

    private func record(_ frame: ARFrame) {
        active.withLock { state in
            guard var recording = state else {
                return
            }
            let sample = FrameSampleFactory.make(
                from: frame, includingDepth: recording.depthSampler.isDue(at: frame.timestamp))
            if !recording.pipeline.offer(sample) {
                recording.droppedFrames += 1
            } else if sample.depth != nil {
                recording.depthSampler.markQueued()
            }
            state = recording
        }
    }

    func session(_ session: ARSession, cameraDidChangeTrackingState camera: ARCamera) {
        let state = camera.trackingState
        var fields: [String: Any] = ["state": TrackingMessage.code(for: state)]
        fields["reason"] = TrackingMessage.reason(for: state)
        logEvent("tracking", fields)
        continuation.yield(.trackingChanged(
            hint: TrackingMessage.text(for: camera.trackingState),
            status: TrackingStatus(camera.trackingState)))
    }

    func sessionWasInterrupted(_ session: ARSession) {
        logEvent("sessionInterrupted")
        continuation.yield(.interrupted)
    }

    func sessionInterruptionEnded(_ session: ARSession) {
        logEvent("sessionInterruptionEnded")
        continuation.yield(.interruptionEnded)
    }

    /// Lets ARKit find the old origin again after an interruption, so the next segment shares it.
    func sessionShouldAttemptRelocalization(_ session: ARSession) -> Bool {
        true
    }

    func session(_ session: ARSession, didFailWithError error: any Error) {
        logEvent("sessionFailed", ["message": error.localizedDescription])
        continuation.yield(.sessionFailed(error.localizedDescription))
    }

    func session(_ session: ARSession, didAdd anchors: [ARAnchor]) {
        logAnchors("add", anchors)
    }

    func session(_ session: ARSession, didUpdate anchors: [ARAnchor]) {
        logAnchors("update", anchors)
    }

    func session(_ session: ARSession, didRemove anchors: [ARAnchor]) {
        logAnchors("remove", anchors)
    }

    private func logEvent(_ name: String, _ fields: [String: Any] = [:]) {
        raw.withLock { $0 }?.event(name, fields)
    }

    private func logAnchors(_ operation: String, _ anchors: [ARAnchor]) {
        guard let raw = raw.withLock({ $0 }) else {
            return
        }
        let time = lastFrameTime.withLock { $0 }
        for case let anchor as ARMeshAnchor in anchors {
            raw.anchor(operation, LoggedAnchor(
                id: anchor.identifier, time: time, transform: anchor.transform,
                vertexCount: anchor.geometry.vertices.count, faceCount: anchor.geometry.faces.count))
        }
    }
}
