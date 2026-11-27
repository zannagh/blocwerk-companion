/// The state of the recording in progress, guarded by the frame processor's lock.
struct ActiveRecording: Sendable {
    let pipeline: FramePipeline
    var depthSampler = DepthSampler()
    var droppedFrames = 0
}
