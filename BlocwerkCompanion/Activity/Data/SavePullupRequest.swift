import Foundation

struct SavePullupRequest: Codable, Equatable, Sendable {
    let repetitions: Int
    let additionalWeightKg: Double
    let sets: Int
}
