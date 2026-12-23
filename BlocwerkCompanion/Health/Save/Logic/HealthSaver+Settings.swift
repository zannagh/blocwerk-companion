import Foundation
import HealthKit

/// The settings: the switch and removing everything.
extension HealthSaver {
    func status(_ service: any HealthService) async throws -> HealthSaveStatus {
        guard store.isAvailable else {
            return .unavailable
        }
        let state = try memory.read(service.partition)
        // On, it needs no instance to be shown or switched off.
        guard state.isOn else {
            return try await service.optIn() == nil ? .unavailable : .off
        }
        guard store.maySave else {
            return .notAllowed
        }
        return try await seesOverlaps() ? .on : .seesNoOthers
    }

    nonisolated func isOn(_ service: any HealthService) -> Bool {
        (try? memory.read(service.partition))?.isOn ?? false
    }

    /// Whether saving is on and `session` is not from before the day it was switched on: earlier ones are never written.
    nonisolated func mayWrite(_ session: HealthEndedSession, _ service: any HealthService) -> Bool {
        guard let state = try? memory.read(service.partition), state.isOn, let since = state.since else {
            return false
        }
        return session.start >= since
    }

    /// What the last run did with `activity`, while saving is on.
    nonisolated func outcome(of activity: UUID, _ service: any HealthService) -> HealthSaveOutcome? {
        guard let state = try? memory.read(service.partition), state.isOn else {
            return nil
        }
        return state.outcomes?[activity]?.outcome
    }

    /// The last run's outcomes, newest session first, and why it did not get everything done; empty while off.
    nonisolated func lastRun(_ service: any HealthService) -> (entries: [HealthSaveEntry], problem: String?) {
        guard let state = try? memory.read(service.partition), state.isOn else {
            return ([], nil)
        }
        return ((state.outcomes ?? [:]).values.sorted { $0.start > $1.start }, state.problem)
    }

    /// Shows Apple's sheet; sessions from today on are written. Already on, the first day stays: the switch may have
    /// shown off only because the status could not be read.
    func switchOn(_ service: any HealthService, calendar: Calendar = .current) async throws {
        try await store.requestSaveAccess()
        let today = calendar.startOfDay(for: now())
        try memory.update(service.partition) { state in
            if !state.isOn || state.since == nil {
                state.since = today
            }
            state.isOn = true
        }
    }

    /// Notes a session this iPhone ended, so it is the one that saves it.
    nonisolated func noteEnded(_ session: HealthEndedSession, _ service: any HealthService) throws {
        try memory.update(service.partition) { $0.note(session, now: now()) }
    }

    /// What was written stays in Health.
    func switchOff(_ service: any HealthService) async throws {
        try await alone { try self.memory.update(service.partition) { $0.switchOff() } }
    }

    /// Removes every workout this app wrote, for any account and instance, and does not write this account's again.
    @discardableResult
    func removeAll(_ service: any HealthService) async throws -> Int {
        try await alone { try await self.remove(service) }
    }

    private func remove(_ service: any HealthService) async throws -> Int {
        // Without it, this app's own workouts may not be readable: "0 removed" would not be true.
        guard store.maySave else {
            throw HKError(.errorAuthorizationDenied)
        }
        let own = try await store.ownWorkouts(in: nil)
        try memory.update(service.partition) { state in
            for workout in own where workout.sync.instance == service.instanceKey {
                state.records[workout.sync.activity] = HealthSaveRecord(
                    status: .deletedByUser, version: workout.version, start: workout.start)
            }
        }
        let ids = Set(own.map(\.sync))
        try await HealthSaveRun.each(Array(ids)) { try await store.deleteAll($0) }
        return ids.count
    }
}
