import Foundation

/// The landing page's states.
enum VisitState: String, Decodable, Sendable {
    case invalid = "Invalid"
    case expired = "Expired"
    case used = "Used"
    case open = "Open"
    case goToWall = "GoToWall"
    case signedIn = "SignedIn"

    init(from decoder: any Decoder) throws {
        self = VisitState(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .invalid
    }
}
