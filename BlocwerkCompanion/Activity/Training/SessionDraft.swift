import Foundation

/// The sets of a session that was logged and is not saved, or not finished yet.
protocol SessionDraft: Codable, Sendable {
    static var kind: TrainingKind { get }
    /// Tells sessions apart; the instance takes each one once.
    var clientRequestId: UUID { get }
    /// Nil in a draft of an older version.
    var revision: Int? { get }
    var firstSetAt: Date? { get }
    var lastSetAt: Date? { get }
    /// The state to send after each set.
    var soFar: TrainingSoFarRequest { get }
    /// Sends the finished session in one, to an instance that cannot take it set by set.
    func saveWhole(using service: any ActivityService) async throws
}

extension SessionDraft {
    /// Whether a set finished at `time` still belongs to this session; false for one without times.
    func goesOn(at time: Date) -> Bool {
        lastSetAt != nil && TrainingProgress(self).goesOn(at: time)
    }
}

extension HangboardDraft: SessionDraft {
    static let kind = TrainingKind.hangboard

    var soFar: TrainingSoFarRequest {
        TrainingSoFarRequest(
            revision: revision ?? 1, sets: sets.count, additionalWeightKg: weight, edgeSizeMm: edgeSize,
            durationSeconds: sets.reduce(0, +), startedAt: firstSetAt?.formatted(.iso8601), lastSetAt: lastSetAt?.formatted(.iso8601))
    }

    func saveWhole(using service: any ActivityService) async throws {
        try await service.saveHangboard(
            SaveHangboardRequest(
                edgeSizeMm: edgeSize, additionalWeightKg: weight, durationSeconds: sets.reduce(0, +), sets: sets.count,
                clientRequestId: clientRequestId))
    }
}

extension PullupDraft: SessionDraft {
    static let kind = TrainingKind.pullups

    var soFar: TrainingSoFarRequest {
        TrainingSoFarRequest(
            revision: revision ?? 1, sets: sets.count, additionalWeightKg: weight, repetitions: sets.reduce(0, +),
            startedAt: firstSetAt?.formatted(.iso8601), lastSetAt: lastSetAt?.formatted(.iso8601))
    }

    func saveWhole(using service: any ActivityService) async throws {
        try await service.savePullups(
            SavePullupRequest(
                repetitions: sets.reduce(0, +), additionalWeightKg: weight, sets: sets.count, clientRequestId: clientRequestId))
    }
}
