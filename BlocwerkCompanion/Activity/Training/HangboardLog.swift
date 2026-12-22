import Foundation
import Observation

/// A hangboard session in progress: the edge and weight, a stopwatch, and the sets timed so far. Saving sends the
/// whole time over all sets and the number of sets, as the web page does.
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
    /// Sent with every save of this session, so a retry cannot double it.
    private(set) var clientRequestId = UUID()

    private let now: @Sendable () -> Date
    private let store: TrainingDraftStore
    /// Whose sets these are; nil until the log was open for somebody signed in.
    private var seat: TrainingSeat?

    init(now: @escaping @Sendable () -> Date = { .now }, store: TrainingDraftStore = TrainingDraftStore()) {
        self.now = now
        self.store = store
    }

    var isRunning: Bool {
        startedAt != nil
    }

    var totalSeconds: Double {
        sets.reduce(0, +)
    }

    var request: SaveHangboardRequest {
        SaveHangboardRequest(
            edgeSizeMm: edgeSize, additionalWeightKg: weight, durationSeconds: totalSeconds, sets: sets.count,
            clientRequestId: clientRequestId)
    }

    func stepEdge(by delta: Int) {
        edgeSize = max(Self.minimumEdge, edgeSize + delta)
    }

    func stepWeight(by delta: Double) {
        weight = max(0, weight + delta)
    }

    func start() {
        startedAt = now()
    }

    func stop() {
        guard let startedAt else {
            return
        }
        sets.append(now().timeIntervalSince(startedAt))
        self.startedAt = nil
    }

    func discard(instance: String? = nil) {
        let thrownAway = clientRequestId
        sets.removeAll()
        startedAt = nil
        clientRequestId = UUID()
        if let instance {
            store.clear(thrownAway, instance: instance)
        }
    }

    /// The log is open for `seat`. Sets of somebody else are kept for them and leave the screen; the reader's own that
    /// were logged but not saved come back. While nobody is signed in, the sets stay for the next sign-in.
    func open(for seat: TrainingSeat) {
        guard seat.reader.isKnown else {
            return
        }
        if let before = self.seat, !before.isStill(seat) {
            leave(for: before)
        }
        self.seat = seat
        restoreUnsent(seat)
    }

    private func leave(for before: TrainingSeat) {
        if !sets.isEmpty, !isFinished {
            store.save(draft, instance: before.instance, reader: before.reader)
        }
        discard()
        edgeSize = 20
        weight = 0
        isFinished = false
        notice = nil
    }

    private func restoreUnsent(_ seat: TrainingSeat) {
        guard sets.isEmpty, let draft = store.load(HangboardDraft.self, instance: seat.instance, reader: seat.reader) else {
            return
        }
        edgeSize = draft.edgeSize
        weight = draft.weight
        sets = draft.sets
        clientRequestId = draft.clientRequestId
        notice = "Restored your unsent session."
    }

    func elapsed(at date: Date) -> TimeInterval {
        startedAt.map { max(0, date.timeIntervalSince($0)) } ?? 0
    }

    private var draft: HangboardDraft {
        HangboardDraft(edgeSize: edgeSize, weight: weight, sets: sets, clientRequestId: clientRequestId)
    }

    /// Sends the sets with the key of `reader`, who has to be the person who logged them.
    func finish(using service: (any ActivityService)?, reader: MarkReader) async {
        guard let service, !sets.isEmpty, !isSaving else {
            return
        }
        let instance = service.cacheIdentity
        let shown = clientRequestId
        open(for: TrainingSeat(instance: instance, reader: reader))
        guard clientRequestId == shown else {
            return
        }
        // Kept: the screen may be somebody else's when the answer comes.
        let sent = draft
        isSaving = true
        defer { isSaving = false }
        do {
            try await service.saveHangboard(request)
            store.clear(sent.clientRequestId, instance: instance)
            if clientRequestId == sent.clientRequestId {
                isFinished = true
            }
        } catch {
            store.save(sent, instance: instance, reader: reader)
            if clientRequestId == sent.clientRequestId {
                notice = TrainingSaveError.message(for: error)
            }
        }
    }
}
