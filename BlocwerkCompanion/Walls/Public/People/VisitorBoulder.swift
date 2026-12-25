import Foundation

/// What people wrote and did on one boulder of a public wall (`GET /api/walls/{w}/boulders/{b}/visitor`).
struct VisitorBoulder: Decodable, Equatable, Sendable {
    /// The oldest first.
    let comments: [VisitorRemark]
    /// The newest first.
    let activity: [VisitorActivity]
}
