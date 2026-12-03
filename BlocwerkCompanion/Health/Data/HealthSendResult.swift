import Foundation

/// What the instance did with a workout's times.
enum HealthSendResult: Hashable, Sendable {
    case saved
    /// Refused (typed length, changed activity, overlap, switched off) or no longer there; nothing changed.
    case refused(String)
}
