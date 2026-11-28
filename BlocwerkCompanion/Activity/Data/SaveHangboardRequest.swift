import Foundation

struct SaveHangboardRequest: Codable, Equatable, Sendable {
    let edgeSizeMm: Int
    let additionalWeightKg: Double
    let durationSeconds: Double
    let sets: Int
}
