/// The open video of the segment being recorded.
struct SegmentOutput {
    let video: VideoWriter
    /// ARFrame timestamp of the segment's first video frame.
    let startTime: Double
    /// Index into the manifest's segments.
    let index: Int
}
