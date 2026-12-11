import Foundation
import os

/// Writes ended climbing sessions that no other source's climbing workout covers to Apple Health, and keeps what it wrote in step with
/// the instance. It runs on the same occasions as `HealthSync`; whatever fails is tried again on the next one, because
/// each run starts from what is really in Health.
actor HealthSaver {
    /// How far back written workouts are still kept in step.
    static let longest: TimeInterval = 365 * 86_400

    static let shared = HealthSaver()
    static let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "blocwerk", category: "health-save")

    let store: any HealthWorkoutStore
    let memory: HealthSaveMemory
    let now: @Sendable () -> Date
    /// This device's mark on what it writes.
    let device: @Sendable () -> String?
    /// The body weight entered in the app (`HealthBodyWeight`).
    let weight: @Sendable () -> Double?
    private var last: Task<Void, Never>?

    init(
        store: any HealthWorkoutStore = HealthKitWorkoutStore(), memory: HealthSaveMemory = HealthMemory().saved,
        now: @escaping @Sendable () -> Date = { .now }, device: @escaping @Sendable () -> String? = HealthDeviceMark.current,
        weight: @escaping @Sendable () -> Double? = { HealthBodyWeight.entered() }
    ) {
        self.store = store
        self.memory = memory
        self.now = now
        self.device = device
        self.weight = weight
    }

    /// Brings Health in step; returns when a session that is still too fresh can be looked at again.
    @discardableResult
    func run(_ service: any HealthService) async throws -> Date? {
        try await alone { try await self.sync(service) }
    }

    /// One thing at a time, and to its end even when the caller goes away: two runs at once could write twice.
    func alone<Value: Sendable>(_ work: @escaping @Sendable () async throws -> Value) async throws -> Value {
        let before = last
        let task = Task {
            await before?.value
            return try await work()
        }
        last = Task { _ = try? await task.value }
        return try await task.value
    }

    /// Writing waits only for the climber's deletions to be noted: one not noted would be written again. A clean-up that
    /// fails is logged and kept for the settings, and the other sessions are written all the same.
    private func sync(_ service: any HealthService) async throws -> Date? {
        let state = try memory.read(service.partition)
        guard store.isAvailable, store.maySave, state.isOn, let since = state.since else {
            // Write access withdrawn: an earlier "Saved" or "waiting until" would no longer be true.
            if state.outcomes?.isEmpty == false || state.problem != nil {
                keep([:], problem: nil, service)
            }
            return nil
        }
        var run: HealthSaveRun
        let deleted: [UUID]
        do {
            run = try await HealthSaveRun.load(service, store, since: since, state: state, now: now(), device: device())
            deleted = try noteDeleted(run)
        } catch {
            keep(nil, problem: error, service)
            throw error
        }
        var failure: (any Error)?
        let steps: [(inout HealthSaveRun) async throws -> Void] = [
            { try await self.dropDeleted(deleted, $0) }, tidy, removeGone, removeUnfit, linkEnded,
            askNewVersions, backfillEnergy, write,
        ]
        for step in steps {
            do {
                try await step(&run)
            } catch {
                Self.log.error("A Save to Health step failed: \(error.localizedDescription, privacy: .public)")
                failure = failure ?? error
            }
        }
        keep(run.entries, problem: failure, service)
        if let failure {
            throw HealthSaveFailure(cause: failure, next: run.nextLook)
        }
        return run.nextLook
    }

    /// What the run did, for the activity pages and the settings; `outcomes` nil keeps the earlier ones.
    private func keep(_ outcomes: [UUID: HealthSaveEntry]?, problem: (any Error)?, _ service: any HealthService) {
        do {
            try memory.update(service.partition) { state in
                state.outcomes = outcomes ?? state.outcomes
                state.problem = problem.map(HealthSaveOutcome.text(for:))
            }
        } catch {
            Self.log.error("Could not keep what Save to Health did: \(error.localizedDescription, privacy: .public)")
        }
        Task { @MainActor in
            NotificationCenter.default.post(name: .healthSaveChanged, object: nil)
        }
    }
}

extension Notification.Name {
    /// Posted after a "Save to Health" run, so its outcomes are shown again.
    static let healthSaveChanged = Notification.Name("healthSaveChanged")
}
