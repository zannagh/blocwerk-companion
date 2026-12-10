import Foundation

/// Writes ended climbing sessions that no other source's climbing workout covers to Apple Health, and keeps what it wrote in step with
/// the instance. It runs on the same occasions as `HealthSync`; whatever fails is tried again on the next one, because
/// each run starts from what is really in Health.
actor HealthSaver {
    /// How far back written workouts are still kept in step.
    static let longest: TimeInterval = 365 * 86_400

    static let shared = HealthSaver()

    let store: any HealthWorkoutStore
    let memory: HealthSaveMemory
    let now: @Sendable () -> Date
    /// This device's mark on what it writes.
    let device: @Sendable () -> String?
    private var last: Task<Void, Never>?

    init(
        store: any HealthWorkoutStore = HealthKitWorkoutStore(), memory: HealthSaveMemory = HealthMemory().saved,
        now: @escaping @Sendable () -> Date = { .now }, device: @escaping @Sendable () -> String? = HealthDeviceMark.current
    ) {
        self.store = store
        self.memory = memory
        self.now = now
        self.device = device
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

    /// Every step runs even when an earlier one failed, except writing: a record that could not be noted as deleted
    /// would otherwise be written again.
    private func sync(_ service: any HealthService) async throws -> Date? {
        let state = try memory.read(service.partition)
        guard store.isAvailable, store.maySave, state.isOn, let since = state.since else {
            return nil
        }
        var run = try await HealthSaveRun.load(service, store, since: since, state: state, now: now(), device: device())
        var failure: (any Error)?
        for step in [tidy, forgetDeleted, removeGone, removeUnfit] {
            do {
                try await step(&run)
            } catch {
                failure = failure ?? error
            }
        }
        if failure == nil {
            do {
                try await write(&run)
            } catch {
                failure = error
            }
        }
        if let failure {
            throw HealthSaveFailure(cause: failure, next: run.nextLook)
        }
        return run.nextLook
    }
}
