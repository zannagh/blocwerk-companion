import Foundation

/// One row of a wall's (or boulder's) activity log, as `IActivityLogService` gives it. `userId` is nil for an erased
/// or system author, who reads as Ghost.
struct ActivityEntry: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    /// The `ActivityType` name: `BoulderCreated`, `AttemptLogged`, `MemberJoined`, …
    let type: String
    let userId: UUID?
    let userName: String
    let avatarUrl: String?
    let boulderId: UUID?
    let details: String?
    let timestamp: Date
    /// The member a member row is about.
    let subjectUserId: UUID?
    let subjectUserName: String?
}
