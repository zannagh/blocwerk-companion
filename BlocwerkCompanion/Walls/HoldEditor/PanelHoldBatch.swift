import Foundation

/// The editor's changes to one panel, saved in this order: added, updated, marked changed, marked unchanged, deleted.
struct PanelHoldBatch: Encodable, Equatable, Sendable {
    var added: [PanelHoldAdd] = []
    var updated: [PanelHoldUpdate] = []
    var markedChanged: [UUID] = []
    /// "Changed" marks taken back.
    var markedUnchanged: [UUID] = []
    var deleted: [UUID] = []

    var isEmpty: Bool {
        count == 0
    }

    var count: Int {
        added.count + updated.count + markedChanged.count + markedUnchanged.count + deleted.count
    }

    private enum CodingKeys: String, CodingKey {
        case added, updated, markedChanged, markedUnchanged, deleted
    }

    func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(added, forKey: .added)
        try c.encode(updated, forKey: .updated)
        try c.encode(markedChanged.map(WallPaths.id), forKey: .markedChanged)
        // Left out when empty: an older instance gets the request it knows.
        if !markedUnchanged.isEmpty {
            try c.encode(markedUnchanged.map(WallPaths.id), forKey: .markedUnchanged)
        }
        try c.encode(deleted.map(WallPaths.id), forKey: .deleted)
    }
}
