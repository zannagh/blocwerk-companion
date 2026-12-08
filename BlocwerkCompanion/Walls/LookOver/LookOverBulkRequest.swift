import Foundation

/// The body of a group action: the findings shown and confirmed, and for `settle` the kind and its scope.
struct LookOverBulkRequest: Encodable, Equatable, Sendable {
    let findingIds: [UUID]
    var kind: String?
    var onlyWithoutBoulders = false
    var onlyCovered = false

    private enum CodingKeys: String, CodingKey {
        case findingIds, kind, onlyWithoutBoulders, onlyCovered
    }

    func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(findingIds.map(WallPaths.id), forKey: .findingIds)
        try c.encodeIfPresent(kind, forKey: .kind)
        try c.encode(onlyWithoutBoulders, forKey: .onlyWithoutBoulders)
        try c.encode(onlyCovered, forKey: .onlyCovered)
    }
}
