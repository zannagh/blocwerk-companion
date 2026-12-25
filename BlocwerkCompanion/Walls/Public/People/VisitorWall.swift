import Foundation

/// What a public wall shows a visitor about its people (`GET /api/walls/{w}/visitor`). A made-up name is the same within
/// one answer and new in the next, so everything on the screen comes from one answer. No id of a person comes with it.
struct VisitorWall: Decodable, Equatable, Sendable {
    /// The newest first.
    let activity: [VisitorActivity]
    /// The members who share their info; nothing says how many do not.
    let members: [String]
    /// Missing where the owner has not switched it on for visitors.
    let leaderboard: [VisitorScore]?
    /// Whether the web's 3D page of the wall has something to show.
    let view3D: View3DStatus
}
