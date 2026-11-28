import Foundation

/// `GET /api/v1/walls/{w}/boulders/{b}/revise-prefill`: the holds the web's revise page pre-selects on today's wall
/// (by hold lineage), how many of the boulder's holds map to none or were split, and the panel to open on.
struct RevisePrefill: Codable, Equatable, Sendable {
    let holds: [RevisePrefillHold]
    let unmappedCount: Int
    let splitCount: Int
    let startPanelId: UUID?
}
