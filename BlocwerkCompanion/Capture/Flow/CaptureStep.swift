/// Where the capture flow stands; the screen shows a different panel for each.
enum CaptureStep: Equatable, Sendable {
    /// Ready to record: there is nothing to set up first.
    case ready
    case recording
    /// Between segments: the package is open, the video of the last segment closed.
    case paused
    case finishing
    /// The package is closed; the summary and export are shown.
    case finished
}
