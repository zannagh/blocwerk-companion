enum CaptureEvent: Sendable {
    case recorded(RecordingStats)
    case recordingFailed(String)
    case trackingChanged(String?)
    case interrupted
    case sessionFailed(String)
}
