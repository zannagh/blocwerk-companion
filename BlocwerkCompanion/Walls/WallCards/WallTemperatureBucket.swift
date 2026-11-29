import Foundation

/// One bucket of temperature readings.
struct WallTemperatureBucket: Codable, Hashable, Sendable {
    let bucketStart: Date
    let averageCelsius: Double
    let minCelsius: Double
    let maxCelsius: Double
    let sampleCount: Int
}
