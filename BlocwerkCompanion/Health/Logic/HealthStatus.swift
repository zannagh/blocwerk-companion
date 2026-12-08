import Foundation

enum HealthStatus: Equatable, Sendable {
    /// No Health on this device, or an instance without the routes: nothing is shown.
    case unavailable
    case off
    /// The account uses Health but this device does not: reinstalled, signed in again or a second device.
    case offHere
    /// Switched off here; the instance has not heard of it yet.
    case offPending
    case on
}
