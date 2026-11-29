import Foundation

/// A calm note near a limit while recording; nothing is shown while no limit is near.
enum CaptureLimitNote: Equatable, Sendable {
    /// Free space for about this many more minutes at the recording's rate.
    case space(minutes: Int)
    /// This many minutes or less before the length limit.
    case time(minutes: Int)
    /// The package nears what the server takes.
    case packageSize

    var message: String {
        switch self {
        case .space(let minutes):
            "About \(Self.phrase(minutes)) of space left. Finish soon, or pause and free up space."
        case .time(let minutes):
            "About \(Self.phrase(minutes)) left before the \(Self.limitMinutes) minute limit. Finish soon."
        case .packageSize:
            "This scan is nearly as large as the server takes. Finish soon."
        }
    }

    private static var limitMinutes: Int {
        Int(CaptureLimits().maximumDuration / 60)
    }

    private static func phrase(_ minutes: Int) -> String {
        minutes == 1 ? "1 minute" : "\(minutes) minutes"
    }
}
