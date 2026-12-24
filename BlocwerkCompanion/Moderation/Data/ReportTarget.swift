import Foundation

/// The thing a person reports, and whom it is by, for the sheet's "Also block" step.
struct ReportTarget: Identifiable, Hashable, Sendable {
    let kind: ReportKind
    /// The comment, video, photo, boulder, person, gym or request to join.
    let targetId: UUID
    /// The wall it is on; for a person, a wall the reporter shares with them. A person opened from no wall (nil) can
    /// be blocked but not reported. A gym is on no wall.
    let wallId: UUID?
    /// Whom it is by (for a person, the person); nil when the reader may not see who it is.
    var author: ReportAuthor?
    /// In a gym's section, where the gym's team handles the report and no wall is named.
    var isInGym = false

    var id: String { "\(kind.rawValue)-\(targetId)" }

    /// The instance needs a wall to report on, except for a gym and what is in one.
    var isReportable: Bool {
        kind == .gym || wallId != nil || isInGym
    }
}
