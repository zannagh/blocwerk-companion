import Foundation

/// Why a finding needs a look (the server's `LookOverFindingKind`, sent as its number).
enum LookOverKind: Int, Decodable, Sendable {
    case possiblyRemoved = 0
    case unsureMatch = 1
    case conflictingNew = 2
    case matchedToHandPlaced = 3
    case handPlacedAmbiguous = 4
    case replacedByOther = 5
    case notFound = 6
    case sameSpot = 7
    case discardedDetection = 8
    case unsureLink = 9
    case suspectedMove = 10
    case scanUnsure = 11
    case other = -1

    init(from decoder: any Decoder) throws {
        self = LookOverKind(rawValue: try decoder.singleValueContainer().decode(Int.self)) ?? .other
    }

    /// The name the group actions send as `kind`.
    var settleName: String? {
        switch self {
        case .unsureMatch: "UnsureMatch"
        case .sameSpot: "SameSpot"
        case .discardedDetection: "DiscardedDetection"
        case .unsureLink: "UnsureLink"
        default: nil
        }
    }
}
