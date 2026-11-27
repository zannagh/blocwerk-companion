/// Where the capture flow stands; the screen shows a different panel for each.
enum CaptureStep: Equatable, Sendable {
    /// Marking the wall box, then adjusting it; recording starts from here.
    case markWall
    case recording
    /// Between segments: the package is open, the video of the last segment closed.
    case paused
    case finishing
    /// The package is closed; the summary and export are shown.
    case finished
}
