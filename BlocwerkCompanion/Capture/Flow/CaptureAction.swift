/// What the capture screen asks the controller to do.
enum CaptureAction: Equatable, Sendable {
    case resetWallBox
    case setWallHeight(Float)
    case setWallFront(Float)
    case record
    case pause
    case resume
    case finish
    /// Back to marking the wall after the summary; the wall box is kept.
    case newCapture
}
