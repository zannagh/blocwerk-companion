enum CaptureEvent: Sendable {
    case recorded(RecordingStats)
    case recordingFailed(String)
    case trackingChanged(hint: String?, status: TrackingStatus)
    case coverage(CoverageUpdate)
    case interrupted
    case interruptionEnded
    case sessionFailed(String)
}
