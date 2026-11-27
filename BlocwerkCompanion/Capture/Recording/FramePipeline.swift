import Foundation

/// Hands frames to the recorder one at a time and in order, through a short queue.
struct FramePipeline: Sendable {
    /// Each queued frame holds one of ARKit's camera buffers, so the queue stays short.
    static let queueLength = 4
    /// Progress is reported every this many frames, about twice a second.
    private static let reportEvery = 15

    let recorder: any FrameRecording

    private let input: AsyncStream<FrameSample>.Continuation
    private let consumer: Task<Void, Never>

    /// - Parameter depthHandled: called for each frame with depth, once it is known whether the
    ///   depth was written; gets the frame's timestamp.
    init(
        recorder: any FrameRecording,
        depthHandled: @escaping @Sendable (TimeInterval, Bool) -> Void = { _, _ in },
        report: @escaping @Sendable (CaptureEvent) -> Void
    ) {
        let (frames, input) = AsyncStream.makeStream(
            of: FrameSample.self, bufferingPolicy: .bufferingOldest(Self.queueLength))
        self.recorder = recorder
        self.input = input
        consumer = Task {
            var handled = 0
            do {
                for await frame in frames {
                    let written = try await recorder.record(frame)
                    if frame.depth != nil {
                        depthHandled(frame.timestamp, written)
                    }
                    handled += 1
                    if handled % Self.reportEvery == 1 {
                        report(.recorded(await recorder.stats))
                    }
                }
            } catch {
                report(.recordingFailed(error.localizedDescription))
            }
        }
    }

    /// Returns false when the queue is full and the frame is not taken.
    func offer(_ frame: FrameSample) -> Bool {
        if case .enqueued = input.yield(frame) {
            return true
        }
        return false
    }

    /// Waits until the queued frames are written.
    func drain() async {
        input.finish()
        await consumer.value
    }
}
