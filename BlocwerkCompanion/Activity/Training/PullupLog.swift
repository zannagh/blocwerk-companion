import Foundation
import Observation

/// A pull-up session in progress: the weight, the reps of the set being counted and the finished sets. Saving sends
/// the total reps and the number of sets, as the web page does.
@MainActor
@Observable
final class PullupLog {
    private(set) var weight = 0.0
    private(set) var currentReps = 0
    private(set) var sets: [Int] = []
    private(set) var isSaving = false
    private(set) var isFinished = false
    var notice: String?
    /// Sent with every save of this session, so a retry cannot double it.
    private(set) var clientRequestId = UUID()

    private let store: TrainingDraftStore
    /// Whose sets these are; nil until the log was open for somebody signed in.
    private var seat: TrainingSeat?

    init(store: TrainingDraftStore = TrainingDraftStore()) {
        self.store = store
    }

    var totalReps: Int {
        sets.reduce(0, +)
    }

    var request: SavePullupRequest {
        SavePullupRequest(
            repetitions: totalReps, additionalWeightKg: weight, sets: sets.count, clientRequestId: clientRequestId)
    }

    func stepWeight(by delta: Double) {
        weight = max(0, weight + delta)
    }

    func addRep() {
        currentReps += 1
    }

    func undoRep() {
        currentReps = max(0, currentReps - 1)
    }

    func finishSet() {
        guard currentReps > 0 else {
            return
        }
        sets.append(currentReps)
        currentReps = 0
    }

    func discard(instance: String? = nil) {
        let thrownAway = clientRequestId
        sets.removeAll()
        currentReps = 0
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
        finishSet()
        if !sets.isEmpty, !isFinished {
            store.save(draft, instance: before.instance, reader: before.reader)
        }
        discard()
        weight = 0
        isFinished = false
        notice = nil
    }

    private func restoreUnsent(_ seat: TrainingSeat) {
        guard sets.isEmpty, let draft = store.load(PullupDraft.self, instance: seat.instance, reader: seat.reader) else {
            return
        }
        weight = draft.weight
        sets = draft.sets
        clientRequestId = draft.clientRequestId
        notice = "Restored your unsent session."
    }

    private var draft: PullupDraft {
        PullupDraft(weight: weight, sets: sets, clientRequestId: clientRequestId)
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
            try await service.savePullups(request)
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
