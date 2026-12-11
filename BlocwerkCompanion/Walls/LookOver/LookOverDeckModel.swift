import Foundation
import Observation

/// Looking over the wall one finding at a time: answers each as the web's card does (with the boulders as read), takes
/// an answer back while it changed nothing on the wall, and finishes the look-over. Reads the findings again after each.
@MainActor
@Observable
final class LookOverDeckModel {
    let wallId: UUID
    private(set) var deck: LookOverDeck?
    private(set) var failure: String?
    private(set) var isBusy = false
    private(set) var isFinished = false
    private(set) var currentId: UUID?
    /// The finding answered last here, for the Undo note.
    private(set) var lastId: UUID?

    init(wallId: UUID) {
        self.wallId = wallId
    }

    var current: LookOverFinding? {
        guard let queue = deck?.queue else {
            return nil
        }
        return queue.first { $0.id == currentId } ?? queue.first
    }

    var lastAnswered: LookOverFinding? {
        lastId.flatMap { deck?.finding($0) }.flatMap { $0.isOpen ? nil : $0 }
    }

    var openCount: Int {
        deck?.open.count ?? 0
    }

    func load(_ client: APIClient?) async {
        guard let client else {
            failure = "Sign in to look over the wall."
            return
        }
        do {
            let findings = try await client.lookOverFindings(wallId).findings
            deck = LookOverDeck(findings: findings, chip: deck?.chip)
            if let chip = deck?.chip, deck?.chips.contains(where: { $0.title == chip }) != true {
                deck?.chip = nil
            }
            failure = nil
        } catch is CancellationError {
            return
        } catch {
            failure = LookOverGroupsModel.message(for: error)
        }
    }

    func show(chip: String?) {
        deck?.chip = chip
        currentId = nil
    }

    func skip() {
        guard let queue = deck?.queue, let current, let at = queue.firstIndex(of: current), queue.count > 1 else {
            return
        }
        currentId = queue[(at + 1) % queue.count].id
    }

    func answer(_ f: LookOverFinding, _ answer: LookOverAnswerKind, client: APIClient?) async {
        let written = await write(client, after: f) {
            try await $0.answerFinding(self.wallId, findingId: f.id, LookOverAnswerBody(answer: answer, expectedBoulderIds: f.boulders.map(\.id)))
        }
        if written {
            lastId = f.id
        }
    }

    func undo(_ f: LookOverFinding, client: APIClient?) async {
        if await write(client, after: nil, { try await $0.undoFinding(self.wallId, findingId: f.id) }) {
            lastId = nil
            currentId = f.id
        }
    }

    func finish(client: APIClient?) async {
        let open = openCount
        isFinished = await write(client, after: nil) { try await $0.finishLookOver(self.wallId, leaveOpen: open > 0) }
    }

    /// One write, then the findings again (after a refusal too: what is open may have changed). The deck turns to the
    /// finding after the answered one. True when the write went through; false when it was refused, or not sent at all
    /// (signed out, or another write still running).
    private func write(_ client: APIClient?, after answered: LookOverFinding?, _ call: (APIClient) async throws -> WallLookOver?) async -> Bool {
        guard let client, !isBusy else {
            return false
        }
        isBusy = true
        defer { isBusy = false }
        if let answered, let queue = deck?.queue, let at = queue.firstIndex(of: answered) {
            currentId = at + 1 < queue.count ? queue[at + 1].id : at > 0 ? queue[at - 1].id : nil
        }
        var written = false
        do {
            _ = try await call(client)
            failure = nil
            written = true
        } catch {
            failure = LookOverGroupsModel.message(for: error)
            currentId = answered?.id ?? currentId
        }
        let kept = failure
        await load(client)
        failure = kept ?? failure
        return written
    }
}
