import Foundation

/// Body of `PUT …/projects/{id}/draft`: one editor save against the stamp it was made on.
struct TrainingDraftSave: Codable, Hashable, Sendable {
    let stamp: Int
    let added: [TrainingLabelHold]
    let updated: [TrainingLabelHold]
    let deleted: [UUID]

    var isEmpty: Bool {
        added.isEmpty && updated.isEmpty && deleted.isEmpty
    }

    var count: Int {
        added.count + updated.count + deleted.count
    }
}
