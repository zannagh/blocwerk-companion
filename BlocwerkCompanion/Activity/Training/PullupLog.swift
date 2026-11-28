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

    var totalReps: Int {
        sets.reduce(0, +)
    }

    var request: SavePullupRequest {
        SavePullupRequest(repetitions: totalReps, additionalWeightKg: weight, sets: sets.count)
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

    func discard() {
        sets.removeAll()
        currentReps = 0
    }

    func finish(using service: (any ActivityService)?) async {
        guard let service, !sets.isEmpty, !isSaving else {
            return
        }
        isSaving = true
        defer { isSaving = false }
        do {
            try await service.savePullups(request)
            isFinished = true
        } catch {
            notice = ActivityError.message(for: error, doing: "save the session")
        }
    }
}
