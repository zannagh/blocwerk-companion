import Foundation

/// A merge or split that was made: its journal batch (which undoes it), the two holds, and the boulders it touched.
struct HoldToolResult: Decodable, Equatable, Sendable {
    let batchId: UUID
    let keptHoldId: UUID
    let otherHoldId: UUID
    let movedBoulders: Int
    let flaggedForReview: Int
}
