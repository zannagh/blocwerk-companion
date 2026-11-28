import Foundation

/// `GET /api/v1/walls/{w}/hold-links` (admins and moderators): how far the holds are linked across the panels.
struct HoldLinksResponse: Codable, Hashable, Sendable {
    let panelCount: Int
    let linkCount: Int
    let linksFinalized: Bool

    var status: WallLinkStatus {
        WallLinkStatus(panelCount: panelCount, linkCount: linkCount, isFinalized: linksFinalized)
    }
}
