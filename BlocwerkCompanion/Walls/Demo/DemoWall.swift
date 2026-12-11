import Foundation

/// The instance's demo wall (`GET /api/v1/demo`): what an app with no account reads like a share link.
struct DemoWall: Codable, Hashable, Sendable {
    let wallId: UUID
    let name: String
    /// The wall's share token, sent as `?token=` on its document, asset and feed routes. The instance may replace
    /// it, so it is asked again on each start and only kept for reading the saved wall offline.
    let readToken: String
    /// The wall's last change the instance's feed knows of, else when it was made.
    let updatedAt: Date
}
