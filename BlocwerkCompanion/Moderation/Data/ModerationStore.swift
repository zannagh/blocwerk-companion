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

    /// Hides `person` at once, then tells the instance; a refused or failed block shows them again and throws. The
    /// answer goes to the account that blocked, also when another one was opened meanwhile.
    func block(_ person: ReportAuthor, with service: any ModerationService) async throws {
        guard let started = scope else {
            throw ModerationStoreError.noAccount
        }
        let wasBlocked = isBlocked(person.id)
        if !wasBlocked {
            blocked.insert(BlockedPerson(userId: person.id, name: person.name, blockedAt: .now), at: 0)
        }
        do {
            let answer = try await service.block(person.id)
            update(started) { $0.blocked = [answer] + $0.blocked.filter { $0.userId != person.id } }
        } catch {
            if !wasBlocked, scope == started {
                blocked.removeAll { $0.userId == person.id }
            }
            throw error
        }
    }

    /// Lifts a block on the instance first: their content shows again only once that worked.
    func unblock(_ userId: UUID, with service: any ModerationService) async throws {
        guard let started = scope else {
            throw ModerationStoreError.noAccount
        }
        try await service.unblock(userId)
        update(started) { $0.blocked.removeAll { $0.userId == userId } }
    }

    /// A reported comment, clip or photo is hidden on this iPhone from the account that reported it (`scope`, taken
    /// when the report was sent).
    func noteReported(_ id: UUID, in scope: String?) {
        guard let scope else {
            return
        }
        update(scope) { $0.reported.insert(id) }
    }

    /// Changes one account's list: the open one in memory and on disk, another one only on disk.
    private func update(_ target: String, _ change: (inout ModerationFile) -> Void) {
        if target == scope {
            var file = ModerationFile(blocked: blocked, reported: reported)
            change(&file)
            blocked = file.blocked
            reported = file.reported
            save()
        } else {
            var file = ModerationFile.load(from: fileURL(target))
            change(&file)
            file.save(to: fileURL(target))
        }
    }

    private func save() {
        guard let scope else {
            return
        }
        ModerationFile(blocked: blocked, reported: reported).save(to: fileURL(scope))
    }
}
