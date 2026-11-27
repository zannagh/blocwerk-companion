import ARKit
import Synchronization

/// Receives AR frames on its own queue, feeds them to the recording pipeline and passes some
/// to the coverage helper.
final class FrameProcessor: NSObject, ARSessionDelegate, Sendable {
    let queue = DispatchQueue(label: "me.zannagh.blocwerk.ios.frames", qos: .userInitiated)
    let events: AsyncStream<CaptureEvent>
    let coverage: CoverageEngine

    private let continuation: AsyncStream<CaptureEvent>.Continuation
    private let active = Mutex<ActiveRecording?>(nil)
    private let timing = Mutex(CoverageTiming())

    override init() {
        let (events, continuation) = AsyncStream.makeStream(of: CaptureEvent.self)
        self.events = events
        self.continuation = continuation
        coverage = CoverageEngine { continuation.yield(.coverage($0)) }
        super.init()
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
        record(frame)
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
        continuation.yield(.trackingChanged(
            hint: TrackingMessage.text(for: camera.trackingState),
            status: TrackingStatus(camera.trackingState)))
    }

    func sessionWasInterrupted(_ session: ARSession) {
        continuation.yield(.interrupted)
    }

    func sessionInterruptionEnded(_ session: ARSession) {
        continuation.yield(.interruptionEnded)
    }

    /// Lets ARKit find the old origin again after an interruption, so the next segment shares it.
    func sessionShouldAttemptRelocalization(_ session: ARSession) -> Bool {
        true
    }

    func session(_ session: ARSession, didFailWithError error: any Error) {
        continuation.yield(.sessionFailed(error.localizedDescription))
    }
}
