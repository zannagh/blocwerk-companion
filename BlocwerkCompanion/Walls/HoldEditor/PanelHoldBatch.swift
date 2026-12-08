import Foundation

/// The editor's changes to one panel, saved in this order: added, updated, marked changed, deleted.
struct PanelHoldBatch: Encodable, Equatable, Sendable {
    var added: [PanelHoldAdd] = []
    var updated: [PanelHoldUpdate] = []
    var markedChanged: [UUID] = []
    var deleted: [UUID] = []

    var isEmpty: Bool {
        added.isEmpty && updated.isEmpty && markedChanged.isEmpty && deleted.isEmpty
    }

    var count: Int {
        added.count + updated.count + markedChanged.count + deleted.count
    }

    private enum CodingKeys: String, CodingKey {
        case added, updated, markedChanged, deleted
    }

    func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(added, forKey: .added)
        try c.encode(updated, forKey: .updated)
        try c.encode(markedChanged.map(WallPaths.id), forKey: .markedChanged)
        try c.encode(deleted.map(WallPaths.id), forKey: .deleted)
    }
}
