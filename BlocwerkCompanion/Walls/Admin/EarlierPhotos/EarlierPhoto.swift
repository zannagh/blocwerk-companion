import Foundation

/// A photo an update has replaced (`GET /api/v1/walls/{w}/earlier-photos`), the removed ones included.
struct EarlierPhoto: Codable, Hashable, Identifiable, Sendable {
    /// `panel` or `reset`: which list of the server the id belongs to.
    let kind: String
    let id: UUID
    /// Where on the wall it was, in words.
    let position: String
    /// The version that replaced it; the list groups by this.
    let replacedBy: Int
    /// When the wall stopped showing it.
    let until: Date
    let sha: String?
    let removedAt: Date?
    let removedBy: String?
    /// The same picture is on the wall today, so it cannot be removed.
    let isTodays: Bool
    /// Until when the wall's last update can be undone, if removing this photo ends that.
    let endsUndoOf: Date?

    var canBeRemoved: Bool {
        removedAt == nil && !isTodays
    }
}
