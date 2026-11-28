import Foundation

struct PullupDraft: Codable, Equatable, Sendable {
    let weight: Double
    let sets: [Int]
    let clientRequestId: UUID
}
