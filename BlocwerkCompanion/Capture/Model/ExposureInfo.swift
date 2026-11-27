import Foundation

struct ExposureInfo: Codable, Equatable, Sendable {
    /// Seconds.
    var duration: TimeInterval
    /// Exposure offset in EV.
    var offset: Float
    /// ARKit light estimate, about lumens; 1000 is neutral.
    var ambientIntensity: Double?
    /// Kelvin.
    var colorTemperature: Double?
}
