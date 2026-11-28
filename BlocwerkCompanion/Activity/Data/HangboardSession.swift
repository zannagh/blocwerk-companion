import Foundation

struct HangboardSession: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let edgeSizeMm: Int
    let additionalWeightKg: Double
    let durationSeconds: Double
    let sets: Int
    let timestamp: Date
    let notes: String?
}
