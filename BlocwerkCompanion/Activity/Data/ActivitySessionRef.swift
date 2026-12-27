import Foundation

/// A session behind an activity, as the instance names it once it does (the field is not final: all but `id` are optional).
struct ActivitySessionRef: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    var addedAfterwards: Bool? = nil
    var startedAt: Date? = nil
    var endedAt: Date? = nil

    /// What "Change day or length" starts from; nil unless it was added afterwards and has both times.
    var timeTarget: SessionTimeTarget? {
        guard addedAfterwards == true, let startedAt, let endedAt else {
            return nil
        }
        return SessionTimeTarget(id: id, startedAt: startedAt, endedAt: endedAt)
    }
}
