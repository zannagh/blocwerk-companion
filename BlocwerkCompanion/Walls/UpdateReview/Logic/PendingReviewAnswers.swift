import Foundation

/// The answers on their way to the server, in order, and those that could not be sent (kept for Retry). As the web's
/// `PendingAnswers`: a new answer replaces an unsaved one about the same item; a failed batch is kept unless the item
/// was answered again meanwhile.
struct PendingReviewAnswers: Equatable, Sendable {
    private(set) var waiting: [ReviewAnswerItem] = []
    private(set) var unsaved: [ReviewAnswerItem] = []

    var isIdle: Bool {
        waiting.isEmpty && unsaved.isEmpty
    }

    func isWaiting(_ key: String) -> Bool {
        waiting.contains { $0.key == key }
    }

    mutating func add(_ answer: ReviewAnswerItem) {
        unsaved.removeAll { $0.key == answer.key }
        waiting.append(answer)
    }

    /// Everything waiting, in order, as one batch.
    mutating func takeBatch() -> [ReviewAnswerItem] {
        defer { waiting.removeAll() }
        return waiting
    }

    /// A batch that could not be sent: the latest answer per item is kept for Retry, unless it is waiting again.
    mutating func failed(_ batch: [ReviewAnswerItem]) {
        var latest: [String: ReviewAnswerItem] = [:]
        var order: [String] = []
        for answer in batch {
            if latest[answer.key] == nil {
                order.append(answer.key)
            }
            latest[answer.key] = answer
        }
        for key in order where !isWaiting(key) {
            unsaved.removeAll { $0.key == key }
            if let answer = latest[key] {
                unsaved.append(answer)
            }
        }
    }

    /// The unsaved answers, taken back to be sent again.
    mutating func takeUnsaved() -> [ReviewAnswerItem] {
        defer { unsaved.removeAll() }
        return unsaved
    }
}
