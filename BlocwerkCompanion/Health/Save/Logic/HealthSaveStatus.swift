import Foundation

enum HealthSaveStatus: Equatable, Sendable {
    /// No Health on this device, or an instance without the routes.
    case unavailable
    case off
    case on
    /// Switched on, but Health does not let the app write workouts.
    case notAllowed
    /// Switched on, but Health shows no other workout: there are none, or reading is not allowed. Nothing new is written.
    case seesNoOthers

    var isOn: Bool { self == .on || self == .notAllowed || self == .seesNoOthers }
}
