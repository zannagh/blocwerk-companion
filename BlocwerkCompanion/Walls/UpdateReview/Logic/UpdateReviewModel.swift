import Foundation
import Observation

/// The update review screen, as the web's `UpdateReviewScreen`: one item at a time from the shown group, answered on
/// screen at once and turned to the next; the writes go out in order in the background, and what could not be sent is
/// kept for Retry. Apply waits until nothing is in flight or unsaved.
@MainActor
@Observable
final class UpdateReviewModel {
    let wallId: UUID
    let runId: UUID
    private(set) var board: ReviewBoard?
    private(set) var failure: String?
    private(set) var pending = PendingReviewAnswers()
    private(set) var isSending = false
    private(set) var isAccepting = false
    /// The item the deck shows (the first of the queue when it is no longer in it).
    private(set) var currentKey: String?
    /// The last item answered here, for the Undo note.
    private(set) var lastKey: String?
    /// Called after the server took answers, so the Apply panel reads what Apply does now.
    var onAnswered: () -> Void = {}

    init(wallId: UUID, runId: UUID) {
        self.wallId = wallId
        self.runId = runId
    }

    /// Answers on their way or unsaved: Apply waits.
    var isWriting: Bool {
        isSending || isAccepting || !pending.isIdle
    }

    var current: ReviewItem? {
        guard let queue = board?.queue else {
            return nil
        }
        return queue.first { $0.key == currentKey } ?? queue.first
    }

    var lastAnswered: ReviewItem? {
        lastKey.flatMap { board?.item($0) }.flatMap { $0.isAnswered ? $0 : nil }
    }

    func load(_ client: APIClient?) async {
        guard let client else {
            failure = "Sign in to review the update."
            return
        }
        do {
            let review = try await client.updateReview(wallId, runId: runId)
            if var board, pending.isIdle, !isSending {
                board.replace(review)
                self.board = board
            } else if board == nil {
                board = ReviewBoard(review)
            }
            failure = nil
        } catch is CancellationError {
            return
        } catch {
            failure = UpdateReviewErrors.message(for: error)
        }
    }

    func show(panel: UUID?) {
        board?.show(panel: panel)
        currentKey = nil
    }

    func show(group: ReviewGroup) {
        board?.group = group
        currentKey = nil
    }

    /// The deck turns on without answering; the skipped item comes round again.
    func skip() {
        guard let queue = board?.queue, let current, let at = queue.firstIndex(of: current), queue.count > 1 else {
            return
        }
        currentKey = queue[(at + 1) % queue.count].key
    }

    func answer(_ item: ReviewItem, _ answer: ReviewAnswer, client: APIClient?) {
        guard board != nil, answer.isSendable else {
            return
        }
        if answer == .undo {
            currentKey = item.key
            lastKey = nil
        } else if let queue = board?.queue, let at = queue.firstIndex(where: { $0.key == item.key }) {
            // As on the web: the item after the answered one, or the one before at the end.
            currentKey = at + 1 < queue.count ? queue[at + 1].key : at > 0 ? queue[at - 1].key : nil
            lastKey = item.key
        }
        record(ReviewAnswerItem(key: item.key, answer: answer))
        send(client)
    }

    /// Sends the answers that could not be saved again.
    func retry(client: APIClient?) {
        for answer in pending.takeUnsaved() {
            record(answer)
        }
        send(client)
    }

    /// Every unanswered item of the shown group (on the shown panel) takes its suggested answer, by the server from its
    /// own state: an item someone answered meanwhile keeps that answer.
    func acceptAll(client: APIClient?) async {
        guard let client, let group = board?.group, !isAccepting else {
            return
        }
        isAccepting = true
        defer { isAccepting = false }
        do {
            let answered = try await client.acceptReviewGroup(wallId, runId: runId, group: group, panelId: board?.panel)
            failure = answered.error
            await load(client)
            currentKey = nil
            onAnswered()
        } catch {
            failure = UpdateReviewErrors.message(for: error)
        }
    }

    private func record(_ answer: ReviewAnswerItem) {
        board?.record(answer.key, answer.answer)
        pending.add(answer)
        failure = nil
    }

    private func send(_ client: APIClient?) {
        guard let client, !isSending else {
            return
        }
        isSending = true
        Task { await writeLoop(client) }
    }

    private func writeLoop(_ client: APIClient) async {
        while !pending.waiting.isEmpty {
            await write(pending.takeBatch(), client: client)
        }
        isSending = false
        onAnswered()
    }

    private func write(_ batch: [ReviewAnswerItem], client: APIClient) async {
        do {
            let answered = try await client.answerReview(wallId, runId: runId, batch)
            if let failedKey = answered.failedKey {
                let lost = Set(batch.dropFirst(answered.answered).map(\.key))
                let what = ReviewCopy.plural(lost.count, "answer")
                await settle(batch, lost: lost, client: client)
                failure = "\(what) not saved: \(answered.error ?? "the update refused \(failedKey).")"
            } else {
                await settle(batch, lost: [], client: client)
            }
        } catch {
            // Not refused, just not sent: kept for Retry (the screen counts them), never shown as saved.
            pending.failed(batch)
            await settle(batch, lost: Set(batch.map(\.key)), client: client)
        }
    }

    /// The server's review is the truth again for the batch's items nobody answered anew meanwhile; an item whose answer
    /// was lost keeps its local answer only while it is unsaved (so Retry shows what it sends).
    private func settle(_ batch: [ReviewAnswerItem], lost: Set<String>, client: APIClient) async {
        let after = try? await client.updateReview(wallId, runId: runId)
        let unsaved = Set(pending.unsaved.map(\.key))
        board?.settle(after, keys: batch.map(\.key)) { key in
            self.pending.isWaiting(key) || (lost.contains(key) && unsaved.contains(key))
        }
    }
}
