import Foundation
import Observation

/// Looking over the wall, one by one and as a list: answers each finding with the boulders as read, takes an answer
/// back, runs the group actions and finishes. Reads the findings again after each, and judges a failed write by them.
@MainActor
@Observable
final class LookOverDeckModel {
    let wallId: UUID
    private(set) var deck: LookOverDeck?
    private(set) var listing = LookOverListing()
    /// The look-over is waiting, which decides what can be undone.
    private(set) var isPending = true
    private(set) var failure: String?
    /// What a group action did.
    private(set) var notice: String?
    private(set) var isBusy = false
    /// A write got lost and the findings could not be read: no further answer until they are.
    private(set) var isStale = false
    private(set) var isFinished = false
    /// How often the findings were read: what is read beside them is read again with each.
    private(set) var readings = 0
    private(set) var currentId: UUID?
    /// The finding answered last here, for the Undo note.
    private(set) var lastId: UUID?
    private var chosenScope: LookOverScope?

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
        listing.openCount(.all)
    }

    var scope: LookOverScope {
        chosenScope ?? (listing.hasBoulders ? .onBoulders : .all)
    }

    func show(scope: LookOverScope) {
        chosenScope = scope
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

    func load(_ client: APIClient?) async {
        guard let client else {
            failure = "Sign in to look over the wall."
            return
        }
        do {
            take(try await client.lookOverFindings(wallId))
            failure = nil
        } catch is CancellationError {
            return
        } catch {
            failure = LookOverFailure.shown(for: error)
        }
    }

    func answer(
        _ f: LookOverFinding, _ answer: LookOverAnswerKind, newHold: [UUID]? = nil, place: LookOverPlace? = nil, client: APIClient?
    ) async {
        let body = LookOverAnswerBody(
            answer: answer, expectedBoulderIds: f.boulders.map(\.id), newHoldBoulderIds: newHold, targetHoldId: place?.holdId,
            spot: place?.spot)
        let intent = LookOverWrite.answer(f, answer, newHold: newHold, target: place?.holdId)
        let done = await write(client, intent, turningTo: following(f)) {
            try await $0.answerFinding(self.wallId, findingId: f.id, body)
        }
        if done {
            lastId = f.id
        }
    }

    func undo(_ f: LookOverFinding, client: APIClient?) async {
        if await write(client, .undo(f), { try await $0.undoFinding(self.wallId, findingId: f.id) }) {
            lastId = nil
            currentId = f.id
        }
    }

    func run(_ action: LookOverGroupAction, client: APIClient?) async {
        var result: LookOverBulkResult?
        let done = await write(client, .group(action)) {
            result = try await $0.lookOverBulk(self.wallId, action.kind, action.request).result
        }
        if done, let result {
            notice = LookOverCopy.done(action, result)
        }
    }

    func finish(client: APIClient?) async {
        let open = openCount
        isFinished = await write(client, .finish) { try await $0.finishLookOver(self.wallId, leaveOpen: open > 0) }
    }

    private func take(_ read: LookOverFindings) {
        listing.take(read.findings)
        isPending = read.state.pending
        isStale = false
        readings += 1
        deck = LookOverDeck(findings: read.findings, chip: deck?.chip)
        if let chip = deck?.chip, deck?.chips.contains(where: { $0.title == chip }) != true {
            deck?.chip = nil
        }
    }

    /// The finding the deck turns to after this one.
    private func following(_ f: LookOverFinding) -> UUID? {
        guard let queue = deck?.queue, let at = queue.firstIndex(of: f) else {
            return currentId
        }
        return at + 1 < queue.count ? queue[at + 1].id : at > 0 ? queue[at - 1].id : nil
    }

    /// One write, then the findings again. True when it is done; false when it was not, or not sent at all (signed out,
    /// another write still running, or the findings are stale).
    private func write(
        _ client: APIClient?, _ intent: LookOverWrite, turningTo next: UUID? = nil, _ call: (APIClient) async throws -> Void
    ) async -> Bool {
        guard let client, !isBusy, !isStale else {
            return false
        }
        isBusy = true
        defer { isBusy = false }
        let before = currentId
        currentId = next ?? currentId
        notice = nil
        do {
            try await call(client)
        } catch {
            let isDone = await recover(intent, from: error, client: client)
            if !isDone {
                currentId = before
            }
            return isDone
        }
        failure = nil
        await load(client)
        return true
    }

    private func recover(_ intent: LookOverWrite, from error: any Error, client: APIClient) async -> Bool {
        do {
            let read = try await client.lookOverFindings(wallId)
            take(read)
            let outcome = LookOverOutcome(intent, error: error, read: read)
            failure = outcome.failure
            notice = outcome.notice
            return outcome.isDone
        } catch _ {
            // Judged by the write's own error: a refused one is known not to have arrived, whatever the read says.
            isStale = !APIError.isRefusal(error)
            failure = isStale ? LookOverFailure.unknown : LookOverFailure.shown(for: error)
            return false
        }
    }
}
