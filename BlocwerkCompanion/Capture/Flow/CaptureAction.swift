/// What the capture screen asks the controller to do.
enum CaptureAction: Equatable, Sendable {
    case record
    case pause
    case resume
    case finish
    /// Back to ready after the summary.
    case newCapture
}
