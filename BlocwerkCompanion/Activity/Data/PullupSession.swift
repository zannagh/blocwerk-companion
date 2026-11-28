import Foundation

struct PullupSession: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let repetitions: Int
    let additionalWeightKg: Double
    let sets: Int
    let timestamp: Date
    let notes: String?
}
