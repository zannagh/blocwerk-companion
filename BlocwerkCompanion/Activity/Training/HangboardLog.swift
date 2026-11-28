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
        sets.removeAll()
        startedAt = nil
        clientRequestId = UUID()
        if let instance {
            store.clear(kind: .hangboard, instance: instance)
        }
    }

    /// Brings back sets that were logged but not saved on this instance.
    func restoreUnsent(instance: String) {
        guard sets.isEmpty, let draft = store.load(HangboardDraft.self, kind: .hangboard, instance: instance) else {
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

    func finish(using service: (any ActivityService)?) async {
        guard let service, !sets.isEmpty, !isSaving else {
            return
        }
        isSaving = true
        defer { isSaving = false }
        do {
            try await service.saveHangboard(request)
            store.clear(kind: .hangboard, instance: service.cacheIdentity)
            isFinished = true
        } catch {
            store.save(
                HangboardDraft(edgeSize: edgeSize, weight: weight, sets: sets, clientRequestId: clientRequestId),
                kind: .hangboard, instance: service.cacheIdentity)
            notice = TrainingSaveError.message(for: error)
        }
    }
}
