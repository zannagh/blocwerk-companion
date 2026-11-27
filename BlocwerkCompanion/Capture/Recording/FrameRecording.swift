/// What the frame pipeline writes to.
protocol FrameRecording: Actor {
    var stats: RecordingStats { get async }

    /// - Returns: whether the frame, with its depth, was written.
    @discardableResult
    func record(_ sample: FrameSample) async throws -> Bool

    func noteDroppedFrames(_ count: Int) async
}
