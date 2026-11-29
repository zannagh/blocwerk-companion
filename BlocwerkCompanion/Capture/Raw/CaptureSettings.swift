import Foundation

/// How the package was recorded, written into the manifest. The server does not read it (it
/// drops fields it does not know); it documents the package and its raw streams.
struct CaptureSettings: Codable, Equatable, Sendable {
    var clock = "All times are seconds since boot (ARFrame.timestamp, CMLogItem.timestamp, ProcessInfo.systemUptime)."
    var worldAlignment = "gravity"
    var sceneReconstruction = "mesh"
    var videoBitRate = VideoWriter.bitRate
    var videoKeyFrameIntervalSeconds = 1
    var depthSource = "sceneDepth (raw, not smoothed), unfiltered; 16-bit mm PNG, 0 = no value; confidence 0/1/2"
    var depthIntervalSeconds = DepthSampler().interval
    var imuIntervalSeconds = MotionRecorder.interval
    var maximumDurationSeconds = CaptureLimits().maximumDuration
    var rawStreams: [RawStreamInfo] = Self.streams

    static let streams = [
        RawStreamInfo(
            file: RawCapture.eventsFile,
            content: "JSON lines {t, event, wallClock, ...}: recording, segment, pause, resume, finish, tracking "
                + "(state and reason), session runs and resets, interruptions, relocalisation, thermal state, "
                + "memory warnings. The tracking state of a frame is the last tracking event before it.",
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
