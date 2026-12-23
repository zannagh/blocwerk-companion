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
    /// On a boulder's log: the reader's own go this row is about, which they may delete. Nil on every other row.
    var attemptId: UUID? = nil
    /// The day of a go logged on a picked day, to show as it is; nil when `timestamp` gives the day.
    var climbedOn: CalendarDay? = nil
    /// The moment of a go logged later than it was climbed (never together with `climbedOn`).
    var climbedAt: Date? = nil
    /// The laps of a go on a circuit; nil otherwise, and from an older server.
    var laps: Int? = nil
}
