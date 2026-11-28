import Foundation

struct HangboardDraft: Codable, Equatable, Sendable {
    let edgeSize: Int
    let weight: Double
    let sets: [TimeInterval]
    let clientRequestId: UUID
}
