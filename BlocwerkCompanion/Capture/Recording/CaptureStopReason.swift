enum CaptureStopReason: Equatable, Sendable {
    case lowSpace
    case maximumDuration

    var message: String {
        switch self {
        case .lowSpace: "Recording stopped: the device is almost out of free space."
        case .maximumDuration: "Recording stopped at the \(Int(CaptureLimits().maximumDuration / 60)) minute limit."
        }
    }
}
