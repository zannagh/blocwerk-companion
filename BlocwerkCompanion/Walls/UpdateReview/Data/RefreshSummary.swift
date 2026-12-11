import Foundation

/// What Apply would do (`summary` of `GET …/refresh/{r}/summary`), the parts the app shows. Every count defaults to 0,
/// so an older or newer server's summary still reads.
struct RefreshSummary: Decodable, Equatable, Sendable {
    var refound = 0
    var keptInPlace = 0
    var newHolds = 0
    var removed = 0
    var replacedHolds = 0
    var bouldersChanging = 0
    /// Confirm-screen cards nobody answered yet.
    var checksOpen = 0
    var decisionsVersion: String?
    var movedHolds: [MovedHoldLine] = []
    var fullRevision: RefreshFullRevision?

    private enum CodingKeys: String, CodingKey {
        case refound, keptInPlace, newHolds, removed, replacedHolds, bouldersChanging, checksOpen, decisionsVersion, movedHolds, fullRevision
    }

    init() {}

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        refound = try c.decodeIfPresent(Int.self, forKey: .refound) ?? 0
        keptInPlace = try c.decodeIfPresent(Int.self, forKey: .keptInPlace) ?? 0
        newHolds = try c.decodeIfPresent(Int.self, forKey: .newHolds) ?? 0
        removed = try c.decodeIfPresent(Int.self, forKey: .removed) ?? 0
        replacedHolds = try c.decodeIfPresent(Int.self, forKey: .replacedHolds) ?? 0
        bouldersChanging = try c.decodeIfPresent(Int.self, forKey: .bouldersChanging) ?? 0
        checksOpen = try c.decodeIfPresent(Int.self, forKey: .checksOpen) ?? 0
        decisionsVersion = try c.decodeIfPresent(String.self, forKey: .decisionsVersion)
        movedHolds = try c.decodeIfPresent([MovedHoldLine].self, forKey: .movedHolds) ?? []
        fullRevision = try c.decodeIfPresent(RefreshFullRevision.self, forKey: .fullRevision)
    }
}
