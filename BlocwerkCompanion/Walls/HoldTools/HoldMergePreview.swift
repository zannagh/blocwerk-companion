import Foundation

/// What merging two holds would look like (`POST …/holds/merge/preview`).
struct HoldMergePreview: Decodable, Equatable, Sendable {
    /// The hold that should stay.
    let suggestedKeptId: UUID
    let outline: HoldToolOutline
    /// The two outlines did not touch and were bridged.
    let bridged: Bool
    /// How many boulders use each hold, by hold id.
    let boulders: [String: Int]
    let bouldersOnBoth: Int

    func boulderCount(of holdId: UUID) -> Int {
        boulders.first { UUID(uuidString: $0.key) == holdId }?.value ?? 0
    }
}
