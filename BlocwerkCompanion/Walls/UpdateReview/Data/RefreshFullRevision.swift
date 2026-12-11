import Foundation

/// What starting the wall over does instead of carrying holds (`summary.fullRevision`).
struct RefreshFullRevision: Decodable, Equatable, Sendable {
    var holdsCreated = 0
    var oldHoldsRetired = 0
    var bouldersArchived: [String] = []

    private enum CodingKeys: String, CodingKey {
        case holdsCreated, oldHoldsRetired, bouldersArchived
    }

    init(holdsCreated: Int, oldHoldsRetired: Int, bouldersArchived: [String]) {
        self.holdsCreated = holdsCreated
        self.oldHoldsRetired = oldHoldsRetired
        self.bouldersArchived = bouldersArchived
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        holdsCreated = try c.decodeIfPresent(Int.self, forKey: .holdsCreated) ?? 0
        oldHoldsRetired = try c.decodeIfPresent(Int.self, forKey: .oldHoldsRetired) ?? 0
        bouldersArchived = try c.decodeIfPresent([String].self, forKey: .bouldersArchived) ?? []
    }
}
