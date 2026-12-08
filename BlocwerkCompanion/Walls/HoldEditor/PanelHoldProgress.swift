import Foundation

/// What a stopped batch saved, step by step.
struct PanelHoldProgress: Decodable, Equatable, Sendable {
    var savedIds: [String: UUID] = [:]
    var updated: [UUID] = []
    var markedChanged: [UUID] = []
    var deleted: [UUID] = []
    var alreadyGone: [UUID] = []
    var retired: [RetiredBoulder] = []

    /// The saved id of an added hold, by its clientId.
    func savedId(of clientId: UUID) -> UUID? {
        savedIds.first { UUID(uuidString: $0.key) == clientId }?.value
    }
}
