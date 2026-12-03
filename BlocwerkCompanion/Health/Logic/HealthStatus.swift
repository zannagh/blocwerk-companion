import Foundation

enum HealthStatus: Equatable, Sendable {
    /// No Health on this device, or an instance without the routes: nothing is shown.
    case unavailable
    case off
    case on
}
