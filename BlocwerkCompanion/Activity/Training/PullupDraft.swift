import Foundation

struct PullupDraft: Codable, Equatable, Sendable {
    let weight: Double
    let sets: [Int]
    let clientRequestId: UUID
    var revision: Int?
    var firstSetAt: Date?
    var lastSetAt: Date?
}
