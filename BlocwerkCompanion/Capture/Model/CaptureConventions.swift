/// Spells out how to read the numbers, so a package explains itself.
struct CaptureConventions: Codable, Equatable, Sendable {
    var world = "ARKit, gravity aligned: right-handed, +Y up, metres"
    var pose = "4x4 camera-to-world, column-major; camera x right, y up, looking down -Z"
    var intrinsics = "pinhole, in pixels of the video frame"
    var video = "HEVC in native sensor orientation (landscape), not rotated"
    var frames = "frames.jsonl: one JSON object per line; line n describes video frame n"
    var camera = "capture device values read when the frame arrived: lensPosition 0...1, exposureDuration in seconds, whiteBalanceGains red, green, blue"
    var depth = "16-bit PNG, raw scene depth in millimetres, 0 = no value"
    var confidence = "8-bit PNG: 0 low, 1 medium, 2 high"
    var timestamp = "ARFrame timestamp in seconds (monotonic, not wall-clock time)"
    var videoTime = "presentation time in the video file, seconds from its first frame"
}
