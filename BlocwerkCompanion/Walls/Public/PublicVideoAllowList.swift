import Foundation
import Synchronization

/// The clips the visit's list named. The request authorizer lets only these ids through on `/api/beta-videos`, so a
/// clip nobody listed for this wall is never asked for.
final class PublicVideoAllowList: Sendable {
    private let ids = Mutex<Set<UUID>>([])

    func allow(_ more: [UUID]) {
        ids.withLock { $0.formUnion(more) }
    }

    func contains(_ id: UUID) -> Bool {
        ids.withLock { $0.contains(id) }
    }

    /// The id of `/api/beta-videos/{id}` or `/api/beta-videos/{id}/thumbnail`; nil for any other path.
    static func clipId(in path: String) -> UUID? {
        let parts = path.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        guard parts.count >= 4, parts.count <= 5, parts[0].isEmpty, parts[1] == "api", parts[2] == "beta-videos",
              parts.count == 4 || parts[4] == "thumbnail"
        else {
            return nil
        }
        return UUID(uuidString: parts[3])
    }
}
