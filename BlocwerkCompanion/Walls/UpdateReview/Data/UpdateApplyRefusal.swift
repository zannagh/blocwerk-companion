import Foundation

/// The body of a refused Apply (409).
struct UpdateApplyRefusal: Decodable, Sendable {
    var error: String?
    var currentDecisionsVersion: String?
}
