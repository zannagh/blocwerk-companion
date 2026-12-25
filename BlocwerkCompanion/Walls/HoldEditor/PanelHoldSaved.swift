import Foundation

/// A saved batch: each added hold's saved id by its clientId, the boulders the deletions retired, and the panel's holds.
struct PanelHoldSaved: Decodable, Equatable, Sendable {
    let savedIds: [String: UUID]
    let retired: [RetiredBoulder]
    let holds: [PanelHold]
    /// The historic boulders that taken-back marks brought back; nil from an older instance.
    var restoredBoulders: Int? = nil

    var restored: Int {
        restoredBoulders ?? 0
    }
}
