import Foundation
import Synchronization

/// The sample walls' moderation: reports are accepted and blocks are kept in memory, so the screens can be tried
/// without an instance.
final class FixtureModerationService: ModerationService {
    private let blocked = Mutex<[BlockedPerson]>([])

    static let shared = FixtureModerationService()

    func report(_ target: ReportTarget, reason: ReportReason, note: String) async throws {}

    func blocks() async throws -> [BlockedPerson] {
        blocked.withLock { $0 }
    }

    func block(_ userId: UUID) async throws -> BlockedPerson {
        blocked.withLock { list in
            if let known = list.first(where: { $0.userId == userId }) {
                return known
            }
            let person = BlockedPerson(userId: userId, name: "A member", blockedAt: .now)
            list.insert(person, at: 0)
            return person
        }
    }

    func unblock(_ userId: UUID) async throws {
        blocked.withLock { $0.removeAll { $0.userId == userId } }
    }
}
