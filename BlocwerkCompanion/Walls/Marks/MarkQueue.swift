import Foundation
import Observation

/// The reader's mark writes waiting for the instance, kept on disk per instance and sent strictly in order, so a
/// favourite set and cleared offline arrives as set-then-cleared. A write that cannot go now (offline, a server
/// error) stops the queue and is retried with the feed's back-off; a refused one is dropped and its reason shown. A
/// write refused for the community rules stays and waits for the agreement.
/// Each write remembers the account that made it and is sent only while that account is signed in: a 401 keeps the
/// queue, and another account never sends it. Only an explicit sign-out discards it.
@MainActor
@Observable
final class MarkQueue {
    private(set) var entries: [QueuedMark]
    /// The reader's ratings the instance confirmed; a waiting rating shows over it (`rating(for:)`).
    private(set) var ratings: [UUID: Int]
    /// Writes the instance applied whose wall was not read again yet: still shown, so nothing flickers back.
    private(set) var recentlyApplied: [AppliedMark] = []
    /// The last refusal, shown until the next write.
    /// The refused changes, newest first, at most `refusalLimit`; kept with the queue until dismissed.
    private(set) var refusals: [QueuedRefusal]
    /// The signed-in account; only its writes are sent.
    var reader: UUID? {
        didSet {
            if reader != oldValue {
                flush()
            }
        }
    }

    @ObservationIgnored private let writer: any MarkWriter
    @ObservationIgnored private let file: URL?
    @ObservationIgnored private var draining: Task<Void, Never>?
    @ObservationIgnored private var failures = 0
    /// The write being sent right now; it can no longer be taken back.
    @ObservationIgnored private(set) var inFlight: UUID?
    @ObservationIgnored var onApplied: (QueuedMark) -> Void = { _ in }
    /// The instance wants the community rules agreed first; the app shows the sheet. The write stays queued.
    @ObservationIgnored var onTermsRequired: () -> Void = { TermsRefusal.announce() }
    @ObservationIgnored var wait: @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    @ObservationIgnored var jitter: () -> Double = { Double.random(in: 0..<1) }
    @ObservationIgnored var now: () -> Date = { .now }

    /// How long an applied write is shown if its wall is not read again.
    static let appliedLifetime: TimeInterval = 30
    static let refusalLimit = 50

    /// The newest refusal's reason, for readers of the last one.
    var failure: String? {
        refusals.first?.message
    }

    init(writer: any MarkWriter, file: URL?) {
        self.writer = writer
        self.file = file
        let stored = file.map(MarkQueueFile.load) ?? MarkQueueFile()
        entries = stored.entries
        ratings = stored.ratings
        refusals = stored.refusals
    }

    /// Queues a write (as the signed-in reader's) and starts sending.
    func add(_ mark: QueuedMark) {
        var mark = mark
        mark.ownerId = mark.ownerId ?? reader
        entries.append(mark)
        save()
        flush()
    }

    /// Sends what is queued, unless a send is running (it continues with what was added).
    func flush() {
        guard draining == nil, nextToSend != nil else {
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

    /// Forgets every refusal (the connection pill's Dismiss).
    func dismissFailure() {
        refusals = []
        save()
    }

    /// Forgets one refusal (its × in the pill's panel).
    func dismissRefusal(_ id: UUID) {
        refusals.removeAll { $0.id == id }
        save()
    }

    /// Stops sending and forgets everything (an explicit sign-out).
    func discard() {
        draining?.cancel()
        draining = nil
        entries = []
        ratings = [:]
        recentlyApplied = []
        refusals = []
        save()
    }

    /// The first write the signed-in reader may send; those of another account wait for it.
    private var nextToSend: QueuedMark? {
        entries.first { $0.ownerId == nil || $0.ownerId == reader }
    }

    private func drain() async {
        while let head = nextToSend, !Task.isCancelled {
            inFlight = head.id
            let outcome = await writer.send(head)
            inFlight = nil
            guard entries.contains(where: { $0.id == head.id }) else {
                continue
            }
            switch outcome {
            case .applied:
                failures = 0
                applied(head)
            case .permanent(let message):
                refusals = Array(([QueuedRefusal(head, message: message, at: now())] + refusals).prefix(Self.refusalLimit))
                remove(head)
            case .retry:
                failures += 1
                guard (try? await wait(ReconnectDelays.network(failures: failures, jitter: jitter()))) != nil else {
                    return
                }
            case .needsTerms:
                // Kept, not retried on a back-off: the next send is the agreement, a launch or the app coming back.
                onTermsRequired()
                return
            case .signedOut:
                return
            }
        }
    }

    private func applied(_ mark: QueuedMark) {
        if case .setRating(let stars) = mark.action {
            ratings[mark.boulderId] = stars
        }
        recentlyApplied.append(AppliedMark(mark: mark, at: now()))
        remove(mark)
        onApplied(mark)
        if case .logAttempt = mark.action {
            // The day's first go starts a session; a later one moves its closing time.
            NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
        }
    }

    /// A read of the wall that started after these writes were applied has them: they stop being overlaid.
    func settled(_ wallId: UUID, readStartedAt: Date) {
        let cutoff = now().addingTimeInterval(-Self.appliedLifetime)
        recentlyApplied.removeAll { ($0.mark.wallId == wallId && $0.at < readStartedAt) || $0.at <= cutoff }
    }

    /// Takes back a write that has not gone out yet (a go logged by mistake while offline). False once it is sending.
    @discardableResult
    func cancel(_ id: UUID) -> Bool {
        guard inFlight != id, entries.contains(where: { $0.id == id }) else {
            return false
        }
        entries.removeAll { $0.id == id }
        save()
        return true
    }

    private func remove(_ mark: QueuedMark) {
        entries.removeAll { $0.id == mark.id }
        save()
    }

    private func save() {
        if let file {
            MarkQueueFile(entries: entries, ratings: ratings, refusals: refusals).save(to: file)
        }
    }
}
