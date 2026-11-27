import ARKit
import Synchronization

/// Receives AR frames on its own queue and feeds them to the recording pipeline.
final class FrameProcessor: NSObject, ARSessionDelegate, Sendable {
    let queue = DispatchQueue(label: "me.zannagh.blocwerk.ios.frames", qos: .userInitiated)
    let events: AsyncStream<CaptureEvent>

    private let continuation: AsyncStream<CaptureEvent>.Continuation
    private let active = Mutex<ActiveRecording?>(nil)

    override init() {
        (events, continuation) = AsyncStream.makeStream()
        super.init()
    }

    func start(_ recorder: CaptureRecorder) {
        let pipeline = FramePipeline(recorder: recorder) { [continuation] event in
            continuation.yield(event)
        }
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
        let policy = ThermalPolicy(ProcessInfo.processInfo.thermalState)
        guard policy != .stop else {
            return
        }
        active.withLock { state in
            guard var recording = state else {
                return
            }
            let isDue = recording.depthSampler.isDue(
                at: frame.timestamp, intervalScale: policy.intervalScale)
            let sample = FrameSampleFactory.make(from: frame, includingDepth: isDue)
            if !recording.pipeline.offer(sample) {
                recording.droppedFrames += 1
            } else if sample.depth != nil {
                recording.depthSampler.markSampled(at: frame.timestamp)
            }
            state = recording
        }
    }

    func session(_ session: ARSession, cameraDidChangeTrackingState camera: ARCamera) {
        continuation.yield(.trackingChanged(TrackingMessage.text(for: camera.trackingState)))
    }

    func sessionWasInterrupted(_ session: ARSession) {
        continuation.yield(.interrupted)
    }

    func session(_ session: ARSession, didFailWithError error: any Error) {
        continuation.yield(.sessionFailed(error.localizedDescription))
    }
}
