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
        sets.removeAll()
        currentReps = 0
        clientRequestId = UUID()
        if let instance {
            store.clear(kind: .pullups, instance: instance)
        }
    }

    /// Brings back sets that were logged but not saved on this instance.
    func restoreUnsent(instance: String) {
        guard sets.isEmpty, let draft = store.load(PullupDraft.self, kind: .pullups, instance: instance) else {
            return
        }
        weight = draft.weight
        sets = draft.sets
        clientRequestId = draft.clientRequestId
        notice = "Restored your unsent session."
    }

    func finish(using service: (any ActivityService)?) async {
        guard let service, !sets.isEmpty, !isSaving else {
            return
        }
        isSaving = true
        defer { isSaving = false }
        do {
            try await service.savePullups(request)
            store.clear(kind: .pullups, instance: service.cacheIdentity)
            isFinished = true
        } catch {
            store.save(
                PullupDraft(weight: weight, sets: sets, clientRequestId: clientRequestId),
                kind: .pullups, instance: service.cacheIdentity)
            notice = TrainingSaveError.message(for: error)
        }
    }
}
