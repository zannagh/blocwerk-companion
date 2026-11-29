import Foundation

extension Notification.Name {
    /// Posted when a live session starts or ends, so the bottom bar can show or drop its Session item.
    static let climbingSessionChanged = Notification.Name("climbingSessionChanged")
}
