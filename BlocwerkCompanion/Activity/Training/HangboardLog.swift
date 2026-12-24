import Foundation
import Observation

/// A hangboard session in progress: the edge and weight, a stopwatch, and the sets timed so far. Each set
/// is saved when it is finished: the whole time over all sets and their number, as on the web page.
@MainActor
@Observable
final class HangboardLog {
    static let minimumEdge = 6

    private(set) var edgeSize = 20
    private(set) var weight = 0.0
    private(set) var sets: [TimeInterval] = []
    private(set) var startedAt: Date?
    private(set) var isSaving = false
    private(set) var isFinished = false
    var notice: String?
    private(set) var progress = TrainingProgress()
    let sync: TrainingSync<HangboardDraft>

    private let now: @Sendable () -> Date
    private let store: TrainingDraftStore
    /// Whose sets these are; nil until the log was open for somebody signed in.
    private var seat: TrainingSeat?

    init(now: @escaping @Sendable () -> Date = { .now }, store: TrainingDraftStore = TrainingDraftStore()) {
        self.now = now
        self.store = store
        sync = TrainingSync(store: store)
    }

    var isRunning: Bool {
        startedAt != nil
    }

    var totalSeconds: Double {
        sets.reduce(0, +)
    }

    var clientRequestId: UUID {
        progress.key
    }

    func stepEdge(by delta: Int) {
        setLoad(edge: max(Self.minimumEdge, edgeSize + delta), weight: weight)
    }

    func stepWeight(by delta: Double) {
        setLoad(edge: edgeSize, weight: max(0, weight + delta))
    }

    private func setLoad(edge: Int, weight newWeight: Double) {
        guard edge != edgeSize || newWeight != weight else {
            return
        }
        startAnew(at: now())
        (edgeSize, weight) = (edge, newWeight)
        if !sets.isEmpty {
            progress.loadChanged()
            keep()
        }
    }

    func start() {
        startedAt = now()
    }

    func stop() {
        guard let startedAt else {
            return
        }
        let stopped = now()
        startAnew(at: stopped)
        sets.append(stopped.timeIntervalSince(startedAt))
        self.startedAt = nil
        progress.setFinished(at: stopped)
        keep()
    }

    /// The reader throws the session away. The instance hears of it from `sendThrownAway`.
    func discard(instance: String? = nil) {
        let thrownAway = sets.isEmpty ? nil : clientRequestId
        sets.removeAll()
        startedAt = nil
        progress = TrainingProgress()
        guard let instance, let thrownAway else {
            return
        }
        if let seat {
            store.throwAway(thrownAway, kind: HangboardDraft.kind, instance: instance, reader: seat.reader)
        } else {
            store.clear(thrownAway, instance: instance)
        }
    }

    /// The log is open for `seat`. Sets of somebody else are kept for them and leave the screen; the reader's own that
    /// are not saved, or not finished yet, come back. While nobody is signed in, the sets stay for the next sign-in.
    func open(for seat: TrainingSeat) {
        guard seat.reader.isKnown else {
            return
        }
        if let before = self.seat, !before.isStill(seat) {
            leave(for: before)
        }
        self.seat = seat
        store.dropEnded(instance: seat.instance, at: now())
        restore(seat)
    }

    private func leave(for before: TrainingSeat) {
        if !sets.isEmpty, !isFinished, !sync.isSaved(progress) {
            store.save(draft, instance: before.instance, reader: before.reader, savedId: sync.savedId(of: progress))
        }
        discard()
        edgeSize = 20
        weight = 0
        isFinished = false
        notice = nil
    }

    private func restore(_ seat: TrainingSeat) {
        guard sets.isEmpty, let draft = store.load(HangboardDraft.self, instance: seat.instance, reader: seat.reader, at: now())
        else {
            return
        }
        edgeSize = draft.edgeSize
        weight = draft.weight
        sets = draft.sets
        progress = TrainingProgress(draft)
        if let id = store.sentId(progress.key, instance: seat.instance) {
            sync.goOn(progress, id: id)
            notice = "Your session goes on."
        } else if let refusal = store.refusal(progress.key, instance: seat.instance) {
            sync.goOn(progress, refused: refusal)
            notice = TrainingSaveError.message(for: refusal)
        } else {
            notice = "Restored your unsent session."
        }
    }

    func elapsed(at date: Date) -> TimeInterval {
        startedAt.map { max(0, date.timeIntervalSince($0)) } ?? 0
    }

    private var draft: HangboardDraft {
        HangboardDraft(
            edgeSize: edgeSize, weight: weight, sets: sets, clientRequestId: clientRequestId, revision: progress.revision,
            firstSetAt: progress.firstSetAt, lastSetAt: progress.lastSetAt)
    }

    /// Sends the sets so far with the key of `reader`; the screen says how it stands, and Finish says what went wrong.
    func autosave(using service: (any ActivityService)?, reader: MarkReader) async {
        guard let service, reader.isKnown, !sets.isEmpty, !isFinished, isStillOpen(on: service, for: reader) else {
            return
        }
        // A refusal is about this session alone: the others still go.
        if case .failed = await sync.push(using: service, current: { unsent }) {
            return
        }
        await sync.sendWaiting(using: service, reader: reader, except: clientRequestId)
    }

    /// Sends the sets with the key of `reader`, who has to be the person who logged them.
    func finish(using service: (any ActivityService)?, reader: MarkReader) async {
        guard let service, !sets.isEmpty, !isSaving, isStillOpen(on: service, for: reader) else {
            return
        }
        // Kept: the screen may be somebody else's when the answer comes.
        let sent = clientRequestId
        if !sync.isSaved(progress) {
            store.save(
                draft, instance: service.cacheIdentity, reader: reader.isKnown ? reader : seat?.reader ?? reader,
                savedId: sync.savedId(of: progress))
        }
        isSaving = true
        defer { isSaving = false }
        let failure = await sync.finish(using: service) { clientRequestId == sent ? unsent : nil }
        guard clientRequestId == sent else {
            return
        }
        if let failure {
            notice = TrainingSaveError.message(for: failure)
        } else {
            isFinished = true
        }
    }

    /// Tells the instance about sessions that were discarded.
    func sendThrownAway(using service: (any ActivityService)?, reader: MarkReader) async {
        if let service, reader.isKnown {
            await sync.sendThrownAway(using: service, reader: reader)
        }
    }

    /// Whether the sets on the screen are still there once the screen knows who is signed in.
    private func isStillOpen(on service: any ActivityService, for reader: MarkReader) -> Bool {
        let shown = clientRequestId
        open(for: TrainingSeat(instance: service.cacheIdentity, reader: reader))
        return clientRequestId == shown
    }

    private var unsent: HangboardDraft? {
        sets.isEmpty ? nil : draft
    }

    /// A set, an edge or a weight long after the last set belongs to a new session; the earlier one is kept and sent
    /// as it is. The same after the session was deleted elsewhere: the instance takes no more sets for it.
    private func startAnew(at time: Date) {
        let isGone = sync.refusal(of: progress)?.isGone == true
        if !sets.isEmpty, isGone || !progress.goesOn(at: time) {
            sets.removeAll()
            progress = TrainingProgress()
            notice = (isGone ? "The session was deleted elsewhere, so you started a new one." : "You started a new session.")
                + " The earlier sets are kept as their own."
        }
    }

    /// Every change is on this iPhone before it is sent.
    private func keep() {
        if let seat, !sets.isEmpty {
            store.save(draft, instance: seat.instance, reader: seat.reader, savedId: sync.savedId(of: progress))
        }
    }
}
