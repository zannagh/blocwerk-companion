import Foundation
import Observation

/// The reader's mark writes waiting for the instance, kept on disk per instance and sent strictly in order, so a
/// favourite set and cleared offline arrives as set-then-cleared. A write that cannot go now (offline, a server
/// error) stops the queue and is retried with the feed's back-off; a refused one is dropped and its reason shown. A
/// write refused for the community rules stays and waits for the agreement.
/// Each write remembers the account and the key that made it and is sent only for them: a 401 keeps the queue, and
/// another account never sends it. One made under an earlier sign-in that was never named waits for the reader's word
/// (`unclear`). An explicit sign-out deletes the writes of that account and no others.
@MainActor
@Observable
final class MarkQueue {
    var entries: [QueuedMark]
    /// The reader's ratings the instance confirmed; a waiting rating shows over it (`rating(for:)`).
    private(set) var ratings: [UUID: Int]
    /// Writes the instance applied whose wall was not read again yet: still shown, so nothing flickers back.
    private(set) var recentlyApplied: [AppliedMark] = []
    /// The logs and deletes the instance applied whose boulder's activity was not read again yet. They stay without a time
    /// limit: a log that vanished would be entered twice.
    private(set) var unlisted: [AppliedMark] = []
    /// The last refusal, shown until the next write.
    /// The refused changes, newest first, at most `refusalLimit`; kept with the queue until dismissed.
    private(set) var refusals: [QueuedRefusal]
    /// The instance's sentences about writes it stored differently, oldest first, until the pill takes them.
    private(set) var notices: [String] = []
    /// Who is signed in; only their writes are sent. Changes together with the writer, which signs with their key.
    private(set) var reader = MarkReader()

    @ObservationIgnored private var writer: any MarkWriter
    @ObservationIgnored private let file: URL?
    @ObservationIgnored private var draining: Task<Void, Never>?
    @ObservationIgnored private var failures = 0
    /// Writes the instance refused until the account agrees to the community rules. They stay queued but are skipped, so
    /// the ratings and ascents behind them still go; `resumeAfterTerms` sends them again.
    private(set) var parkedForTerms: Set<UUID> = []
    /// The instance refused this app's version: nothing is sent until the next write, start or update.
    private(set) var isHeldForUpdate = false
    /// The instance's partition, so a refusal is only acted on for the instance the app has open.
    @ObservationIgnored var partition: String?
    /// The write being sent right now; it can no longer be taken back.
    @ObservationIgnored private(set) var inFlight: UUID?
    @ObservationIgnored var onApplied: (QueuedMark) -> Void = { _ in }
    /// The instance wants the community rules agreed first (the account that wrote the refused write, or nil); the app
    /// shows the sheet. Called once per pause, not per refused write. The write stays queued.
    @ObservationIgnored var onTermsRequired: (UUID?) -> Void = { _ in }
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
        onTermsRequired = { [weak self] owner in TermsRefusal.announce(owner: owner, partition: self?.partition) }
    }

    /// Another account or key is signed in, or the instance has now named the account: from here on their writes go, with
    /// their key. `writer` nil keeps the one in use.
    func signIn(_ reader: MarkReader, writer: (any MarkWriter)? = nil) {
        guard reader != self.reader else {
            return
        }
        self.reader = reader
        if let writer {
            self.writer = writer
        }
        parkedForTerms = []
        nameOwnWrites()
        flush()
    }

    /// Queues a write (as the signed-in reader's) and starts sending.
    func add(_ mark: QueuedMark) {
        var mark = mark
        if mark.ownerId == nil, mark.ownerTag == nil {
            mark.ownerId = reader.accountId
            mark.ownerTag = reader.keyTag
        }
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
            // Cancelled, another send may be running already.
            if !Task.isCancelled {
                self?.draining = nil
            }
        }
    }

    /// The account agreed: the parked writes go again.
    func resumeAfterTerms() {
        parkedForTerms = []
        flush()
    }

    /// Hands the oldest notice to whoever shows it, once.
    func takeNotice() -> String? {
        notices.isEmpty ? nil : notices.removeFirst()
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

    /// The reader signed out: their writes go, those of another account and the unclear ones stay. Nothing is sent until
    /// the next sign-in, not even with a key the instance could not be told to revoke.
    func signOut(_ reader: MarkReader) {
        entries.removeAll { reader.owns($0) }
        forgetReader()
        self.reader = MarkReader()
        writer = SignedOutMarkWriter()
    }

    /// Stops sending and forgets everything (the samples).
    func discard() {
        entries = []
        forgetReader()
    }

    private func forgetReader() {
        draining?.cancel()
        draining = nil
        failures = 0
        parkedForTerms = []
        isHeldForUpdate = false
        ratings = [:]
        recentlyApplied = []
        unlisted = []
        refusals = []
        notices = []
        save()
    }

    /// The first write the signed-in reader may send; those of another account wait for it.
    private var nextToSend: QueuedMark? {
        entries.first { reader.ownership(of: $0) == .mine && !parkedForTerms.contains($0.id) }
    }

    private func drain() async {
        while let head = nextToSend, !Task.isCancelled {
            inFlight = head.id
            let sentFor = reader
            let outcome = await writer.send(head)
            if inFlight == head.id {
                inFlight = nil
            }
            guard entries.contains(where: { $0.id == head.id }) else {
                continue
            }
            isHeldForUpdate = outcome == .needsUpdate
            switch outcome {
            case .needsUpdate:
                return
            case .applied:
                failures = 0
                applied(head)
            case .noted(let sentence):
                failures = 0
                notices.append(sentence)
                applied(head)
            case .permanent(let message):
                refusals = Array(([QueuedRefusal(head, message: message, at: now())] + refusals).prefix(Self.refusalLimit))
                remove(head)
            case .retry:
                failures += 1
                guard (try? await wait(ReconnectDelays.network(failures: failures, jitter: jitter()))) != nil else {
                    return
                }
            case .needsTerms where reader != sentFor:
                // The answer is for the reader before: asked again, or left waiting for them.
                break
            case .needsTerms:
                // Kept and skipped, not retried on a back-off: what is behind it still goes, and it is sent again after
                // the agreement or the next launch. The sheet is asked for once per pause.
                let firstOfPause = parkedForTerms.isEmpty
                parkedForTerms.insert(head.id)
                if firstOfPause {
                    onTermsRequired(head.ownerId)
                }
            case .signedOut:
                // Someone signed in while this was on its way: theirs go with their own key.
                if reader == sentFor {
                    return
                }
            }
        }
    }

    private func applied(_ mark: QueuedMark) {
        if case .setRating(let stars) = mark.action {
            ratings[mark.boulderId] = stars
        }
        recentlyApplied.append(AppliedMark(mark: mark, at: now()))
        if mark.action.changesActivity {
            unlisted.append(AppliedMark(mark: mark, at: now()))
        }
        remove(mark)
        onApplied(mark)
        switch mark.action {
        case .logAttempt, .logGrade:
            // The day's first go starts a session; a later one moves its closing time.
            NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
        default:
            break
        }
    }

    /// A read of the wall that started after these writes were applied has them: they stop being overlaid.
    func settled(_ wallId: UUID, readStartedAt: Date) {
        let cutoff = now().addingTimeInterval(-Self.appliedLifetime)
        recentlyApplied.removeAll { ($0.mark.wallId == wallId && $0.at < readStartedAt) || $0.at <= cutoff }
    }

    /// The instance answered a read of the boulder's activity started then: it lists what was applied before.
    func listed(_ boulderId: UUID, readStartedAt: Date) {
        unlisted.removeAll { $0.mark.boulderId == boulderId && $0.at < readStartedAt }
    }

    /// Takes back a write that has not gone out yet (a go logged by mistake while offline). False once it is sending.
    @discardableResult
    func cancel(_ id: UUID) -> Bool {
        guard inFlight != id, entries.contains(where: { $0.id == id }) else {
            return false
        }
        entries.removeAll { $0.id == id }
        parkedForTerms.remove(id)
        save()
        return true
    }

    private func remove(_ mark: QueuedMark) {
        entries.removeAll { $0.id == mark.id }
        parkedForTerms.remove(mark.id)
        save()
    }

    func save() {
        if let file {
            MarkQueueFile(entries: entries, ratings: ratings, refusals: refusals).save(to: file)
        }
    }
}
