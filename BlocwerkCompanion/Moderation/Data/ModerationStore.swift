import Foundation
import Observation

/// The reader's block list and the items they reported, for the account signed in on the active instance. The wall
/// documents are built once per wall and shared, so the screens drop what this hides themselves; that is also what
/// makes a block or a report show at once. Both are kept on disk, so they hold offline and after a restart.
@MainActor
@Observable
final class ModerationStore {
    private(set) var blocked: [BlockedPerson] = []
    private(set) var reported: Set<UUID> = []
    /// Which account's file is open: the instance's cache partition and the account id; nil signed out.
    private(set) var scope: String?
    /// Why the last refresh of the block list failed; nil after one that worked.
    private(set) var refreshFailure: String?

    private let fileURL: @Sendable (String) -> URL

    init(fileURL: @escaping @Sendable (String) -> URL = ModerationFile.url(scope:)) {
        self.fileURL = fileURL
    }

    var blockedIds: Set<UUID> {
        Set(blocked.map(\.userId))
    }

    func isBlocked(_ userId: UUID?) -> Bool {
        userId.map { id in blocked.contains { $0.userId == id } } ?? false
    }

    /// Opens another account's file (or none, signed out). The same scope again changes nothing.
    func open(scope next: String?) {
        guard next != scope else {
            return
        }
        scope = next
        refreshFailure = nil
        let file = next.map { ModerationFile.load(from: fileURL($0)) } ?? ModerationFile()
        blocked = file.blocked
        reported = file.reported
    }

    /// Reads the block list from the instance; offline the stored one stays.
    func refresh(from service: (any ModerationService)?) async {
        guard let service, let started = scope else {
            return
        }
        do {
            let list = try await service.blocks()
            guard scope == started else {
                return
            }
            blocked = list
            refreshFailure = nil
            save()
        } catch {
            if scope == started {
                refreshFailure = ModerationServices.message(for: error, doing: "list the people you blocked")
            }
        }
    }

    /// Hides `person` at once, then tells the instance; a refused or failed block shows them again and throws.
    func block(_ person: ReportAuthor, with service: any ModerationService) async throws {
        let before = blocked
        if !isBlocked(person.id) {
            blocked.insert(BlockedPerson(userId: person.id, name: person.name, blockedAt: .now), at: 0)
        }
        do {
            let answer = try await service.block(person.id)
            blocked = [answer] + blocked.filter { $0.userId != person.id }
            save()
        } catch {
            blocked = before
            throw error
        }
    }

    /// Lifts a block on the instance first: their content shows again only once that worked.
    func unblock(_ userId: UUID, with service: any ModerationService) async throws {
        try await service.unblock(userId)
        blocked.removeAll { $0.userId == userId }
        save()
    }

    /// A reported comment, clip, photo or boulder is hidden from the reader on this iPhone.
    func noteReported(_ id: UUID) {
        guard scope != nil else {
            return
        }
        reported.insert(id)
        save()
    }

    private func save() {
        guard let scope else {
            return
        }
        ModerationFile(blocked: blocked, reported: reported).save(to: fileURL(scope))
    }
}
