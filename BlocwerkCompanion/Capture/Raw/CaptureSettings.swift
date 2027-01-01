import Foundation

/// How the package was recorded, written into the manifest. The server does not read it (it
/// drops fields it does not know); it documents the package and its raw streams.
struct CaptureSettings: Codable, Equatable, Sendable {
    var clock = "All times are seconds since the recording started, on one clock for the frames, the depth maps, the "
        + "videos and the raw streams; it runs on through pauses."
    var worldAlignment = "gravity"
    var sceneReconstruction = "mesh"
    /// HEVC at 4K30, bits per second.
    var videoBitRate = VideoWriter.bitRate
    var videoKeyFrameIntervalSeconds = 1
    var depthSource = "sceneDepth (raw, not smoothed), unfiltered; 16-bit mm PNG, 0 = no value; confidence 0/1/2"
    /// The ARKit frame semantic the depth maps come from: "sceneDepth" (raw) or
    /// "smoothedSceneDepth". Raw since the first build; smoothed depth is not even requested.
    var depthSemantic = "sceneDepth"
    /// Seconds between depth maps (0.1: 10 per second); a map that could not be written is taken
    /// on the next frame.
    var depthIntervalSeconds = DepthSampler().interval
    var imuIntervalSeconds = MotionRecorder.interval
    var exposure: String? = "Set by the app: the shutter holds 1/500 s and ISO follows the wall's brightness "
        + "(the format's lowest up to 800); only at the lowest ISO is the shutter shorter. When ISO 800 is too dark "
        + "the shutter lengthens up to 1/250 s, then ISO rises up to 1600. Metered on the wall's part of the image. "
        + "Each change is an `exposure` event; each frame records its ISO, shutter and lens position."
    var focus: String? = "Continuous autofocus (lens position per frame)."
    var whiteBalance: String? = "Automatic until recording starts (at least 1 s into the session), then locked."
    /// Recorded time over all segments; paused time does not count.
    var maximumDurationSeconds = CaptureLimits().maximumDuration
    var rawStreams: [RawStreamInfo] = Self.streams

    static let streams = [
        RawStreamInfo(
            file: RawCapture.eventsFile,
            content: "JSON lines {t, event, wallClock, ...}: recording, segment, pause, resume, finish, tracking "
                + "(state and reason), session runs and resets, interruptions, relocalisation, thermal state, "
                + "memory warnings, exposure changes, the guidance shown (stage, hint, slower, stageSkipped), "
                + "taps ignored while recording, a video that broke off (with its error codes) and the one-time "
                + "low-light note. The tracking state of a frame is the last tracking event before it.",
            rate: "on change"),
        RawStreamInfo(
            file: RawCapture.anchorsFile,
            content: "JSON lines {t, op add|update|remove, id, transform (4x4 anchor-to-world, column-major), "
                + "vertices, faces}: ARKit's corrections of the mesh anchors over time. mesh/arkit.ply is the "
                + "final mesh in world coordinates.",
            rate: "on add/remove; updates when an anchor moves, or at most 1/s when its geometry changes"),
        RawStreamInfo(file: MotionRecorder.files[0], content: "raw gyroscope", rate: "100 Hz"),
        RawStreamInfo(file: MotionRecorder.files[1], content: "raw accelerometer", rate: "100 Hz"),
        RawStreamInfo(file: MotionRecorder.files[2], content: "raw magnetometer", rate: "100 Hz"),
        RawStreamInfo(file: MotionRecorder.files[3], content: "Core Motion device motion", rate: "100 Hz"),
    ]
}
