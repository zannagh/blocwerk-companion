import Foundation

/// `GET /api/v1/walls/{w}/temperature?range=`: the latest reading and the window's buckets (a bucket with no
/// readings is absent and drawn as a gap).
struct WallTemperature: Codable, Equatable, Sendable {
    let latestCelsius: Double?
    let latestAt: Date?
    let range: String
    let from: Date?
    let to: Date
    let bucketSeconds: Int
    let buckets: [WallTemperatureBucket]
}
