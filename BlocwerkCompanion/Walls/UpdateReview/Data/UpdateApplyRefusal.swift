import Foundation

/// The body of a refused Apply (409): the sentence, the run's status now (`UpdateRunState`'s numbers) and its version.
struct UpdateApplyRefusal: Decodable, Sendable {
    var error: String?
    var status: Int?
    var currentDecisionsVersion: String?
}
