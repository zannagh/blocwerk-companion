enum CaptureEvent: Sendable {
    case recorded(RecordingStats)
    case recordingFailed(any Error)
    /// The video broke off and the recording goes on in a new segment.
    case videoBroke(VideoFailure)
    case trackingChanged(hint: String?, status: TrackingStatus)
    case coverage(CoverageUpdate)
    case interrupted
    case interruptionEnded
    case sessionFailed(String)
}
