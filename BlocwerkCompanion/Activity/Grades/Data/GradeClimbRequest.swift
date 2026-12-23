import Foundation

/// Logs a climb by its grade. The time is left out: the instance's clock counts, as on the web.
struct GradeClimbRequest: Codable, Equatable, Sendable {
    /// Font or V, as it was picked.
    let grade: String
    let type: AscentType
    /// One per climb, reused when a failed save is tried again: had it arrived after all, it does not count twice.
    var clientRequestId = UUID()
}
