/// The open files of a recording, created with its first frame.
struct RecordingOutput {
    let video: VideoWriter
    let log: FrameLog
    /// ARFrame timestamp of the first video frame.
    let startTime: Double
}
