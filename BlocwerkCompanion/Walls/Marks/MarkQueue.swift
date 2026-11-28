import Foundation
import Observation

/// The reader's mark writes waiting for the instance, kept on disk per instance and sent strictly in order, so a
/// favourite set and cleared offline arrives as set-then-cleared. A write that cannot go now (offline, a server
/// error) stops the queue and is retried with the feed's back-off; a refused one is dropped and its reason shown.
@MainActor
@Observable
final class MarkQueue {
    private(set) var entries: [QueuedMark]
    private(set) var ratings: [UUID: Int]
    /// The last refusal, shown until the next write.
    private(set) var failure: String?

    @ObservationIgnored private let writer: any MarkWriter
    @ObservationIgnored private let file: URL?
    @ObservationIgnored private var draining: Task<Void, Never>?
    @ObservationIgnored private var failures = 0
    @ObservationIgnored var onApplied: (QueuedMark) -> Void = { _ in }
    @ObservationIgnored var wait: @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    @ObservationIgnored var jitter: () -> Double = { Double.random(in: 0..<1) }

    init(writer: any MarkWriter, file: URL?) {
        self.writer = writer
        self.file = file
        let stored = file.map(MarkQueueFile.load) ?? MarkQueueFile()
        entries = stored.entries
        ratings = stored.ratings
    }

    /// Queues a write and starts sending.
    func add(_ mark: QueuedMark) {
        failure = nil
        if case .setRating(let stars) = mark.action {
            ratings[mark.boulderId] = stars
        }
        entries.append(mark)
        save()
        flush()
    }

    /// Sends what is queued, unless a send is running (it continues with what was added).
    func flush() {
        guard draining == nil, !entries.isEmpty else {
            return
        }
        draining = Task { [weak self] in
            await self?.drain()
            self?.draining = nil
        }
    }

    /// Waits for the running send to end (tests).
    func settle() async {
        await draining?.value
    }

    /// Stops sending and forgets everything (the account signed out).
    func discard() {
        draining?.cancel()
        draining = nil
        entries = []
        ratings = [:]
        failure = nil
    }

    func pending(for boulderId: UUID) -> [QueuedMark] {
        entries.filter { $0.boulderId == boulderId }
    }

    private func drain() async {
        while let head = entries.first, !Task.isCancelled {
            switch await writer.send(head) {
            case .applied:
                failures = 0
                remove(head)
                onApplied(head)
            case .permanent(let message):
                failure = message
                remove(head)
            case .retry:
                failures += 1
                do {
                    try await wait(ReconnectDelays.network(failures: failures, jitter: jitter()))
                } catch {
                    return
                }
            case .signedOut:
                return
            }
        }
    }

    private func remove(_ mark: QueuedMark) {
        entries.removeAll { $0.id == mark.id }
        save()
    }

    private func save() {
        if let file {
            MarkQueueFile(entries: entries, ratings: ratings).save(to: file)
        }
    }
}
