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

    private let now: @Sendable () -> Date

    init(now: @escaping @Sendable () -> Date = { .now }) {
        self.now = now
    }

    var isRunning: Bool {
        startedAt != nil
    }

    var totalSeconds: Double {
        sets.reduce(0, +)
    }

    var request: SaveHangboardRequest {
        SaveHangboardRequest(
            edgeSizeMm: edgeSize, additionalWeightKg: weight, durationSeconds: totalSeconds, sets: sets.count)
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

    func discard() {
        sets.removeAll()
        startedAt = nil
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
            isFinished = true
        } catch {
            notice = ActivityError.message(for: error, doing: "save the session")
        }
    }
}
