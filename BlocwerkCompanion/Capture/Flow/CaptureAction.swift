/// What the capture screen asks the controller to do.
enum CaptureAction: Equatable, Sendable {
    case record
    case pause
    case resume
    case finish
    /// On to the next stage of the scan.
    case skipStage
    /// Back to ready after the summary.
    case newCapture
    /// Closes the one-time note.
    case dismissNote
}
