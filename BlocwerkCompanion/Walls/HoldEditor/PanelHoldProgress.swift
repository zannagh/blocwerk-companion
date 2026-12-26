import Foundation

/// What a stopped batch saved, step by step.
struct PanelHoldProgress: Decodable, Equatable, Sendable {
    var savedIds: [String: UUID] = [:]
    var updated: [UUID] = []
    /// Updated holds not written: someone changed them since they were read.
    var stale: [UUID]?
    /// Holds left out for what was sent for them, each with the instance's reason: an added one by its clientId, an
    /// updated one by its id. Nil from an instance that does not say.
    var refused: [String: String]?
    var markedChanged: [UUID] = []
    /// Nil from an instance that does not say.
    var markedUnchanged: [UUID]?
    var deleted: [UUID] = []
    var alreadyGone: [UUID] = []
    var retired: [RetiredBoulder] = []
    /// How many historic boulders the marks taken back brought back; nil from an instance that does not say.
    var restoredBoulders: Int?

    /// The saved id of an added hold, by its clientId.
    func savedId(of clientId: UUID) -> UUID? {
        savedIds.first { UUID(uuidString: $0.key) == clientId }?.value
    }
}
