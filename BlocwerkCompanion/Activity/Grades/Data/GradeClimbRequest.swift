import Foundation

/// Logs a climb by its grade. The time is left out, as on the web: the instance's clock counts, or the start of the
/// session it is added to.
struct GradeClimbRequest: Codable, Equatable, Sendable {
    /// Font or V, as it was picked.
    let grade: String
    let type: AscentType
    /// The ended session it belongs to; nil while climbing now.
    var sessionId: UUID? = nil
    /// One per climb, reused when a failed save is tried again: had it arrived after all, it does not count twice.
    var clientRequestId = UUID()
}
