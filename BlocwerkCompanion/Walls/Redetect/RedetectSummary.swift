import Foundation

/// What an applied re-detect did.
struct RedetectSummary: Decodable, Equatable, Sendable {
    let betterShapes: Int
    let newHolds: Int
    let merges: [RedetectMerge]
    let removed: Int
    var stale: [String] = []

    private enum CodingKeys: String, CodingKey {
        case betterShapes, newHolds, merges, removed, stale
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        betterShapes = try c.decode(Int.self, forKey: .betterShapes)
        newHolds = try c.decode(Int.self, forKey: .newHolds)
        merges = try c.decodeIfPresent([RedetectMerge].self, forKey: .merges) ?? []
        removed = try c.decode(Int.self, forKey: .removed)
        stale = try c.decodeIfPresent([String].self, forKey: .stale) ?? []
    }
}
