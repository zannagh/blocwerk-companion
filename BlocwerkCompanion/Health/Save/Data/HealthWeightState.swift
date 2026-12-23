import Foundation

/// The body weight typed in the app, in kg, and whether it was asked for.
struct HealthWeightState: Codable, Equatable, Sendable {
    var kilograms: Double? = nil
    var asked = false
}
