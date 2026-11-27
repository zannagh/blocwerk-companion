enum CaptureStopReason: Equatable, Sendable {
    case lowSpace
    case maximumDuration

    var message: String {
        switch self {
        case .lowSpace: "Recording stopped: the iPhone is almost out of free space."
        case .maximumDuration: "Recording stopped at the 10 minute limit."
        }
    }
}
