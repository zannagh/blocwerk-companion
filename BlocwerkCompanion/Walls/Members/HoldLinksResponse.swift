import Foundation

/// `GET /api/v1/walls/{w}/hold-links`: how far the holds are linked across the panels (admins and moderators; null for
/// a plain member) and the linked pairs (every member), which make two photos' holds one physical hold.
struct HoldLinksResponse: Codable, Hashable, Sendable {
    let panelCount: Int?
    let linkCount: Int?
    let linksFinalized: Bool?
    /// Absent from an older server's answer.
    let pairs: [[UUID]]?

    /// The editor's link state, or nil for a reader the instance does not give it to.
    var status: WallLinkStatus? {
        guard let panelCount, let linkCount, let linksFinalized else {
            return nil
        }
        return WallLinkStatus(panelCount: panelCount, linkCount: linkCount, isFinalized: linksFinalized)
    }
}
