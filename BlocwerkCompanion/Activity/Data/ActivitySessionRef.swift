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

    /// The activity page offers the change only for exactly one session, added afterwards: the instance refuses an
    /// activity with a second one.
    static func timeTarget(of sessions: [ActivitySessionRef]?) -> SessionTimeTarget? {
        sessions?.count == 1 ? sessions?.first?.timeTarget : nil
    }
}

/// An unreadable `sessions` is "no button", never a failed activity page: a shape other than a list is read as absent,
/// and an element that does not read is dropped.
extension KeyedDecodingContainer {
    func decodeIfPresent(_ type: [ActivitySessionRef].Type, forKey key: Key) throws -> [ActivitySessionRef]? {
        (try? decode([Lossy].self, forKey: key))?.compactMap(\.value)
    }

    private struct Lossy: Decodable {
        let value: ActivitySessionRef?

        init(from decoder: any Decoder) {
            value = try? ActivitySessionRef(from: decoder)
        }
    }
}
