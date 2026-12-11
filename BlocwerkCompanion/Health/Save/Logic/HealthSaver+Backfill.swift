import Foundation

/// Writing past workouts again with their energy: once for all of them, and for one session on demand.
extension HealthSaver {
    /// Once energy may be written, asks for a new version of every workout `HealthEnergyBackfill` finds; the write step
    /// then replaces each with one that has its estimate. Done once per account; a workout whose new version fails
    /// keeps its asked-for version and is written on a later run.
    func backfillEnergy(_ run: inout HealthSaveRun) async throws {
        let state = try memory.read(run.service.partition)
        guard store.maySaveEnergy, state.energyBackfilled != true else {
            return
        }
        let due = HealthEnergyBackfill.due(state, run)
        try memory.update(run.service.partition) { state in
            for id in due {
                state.records[id]?.version += 1
            }
            state.energyBackfilled = true
        }
        if !due.isEmpty {
            Self.log.info("Writing \(due.count) earlier workouts again with their energy")
        }
    }

    /// Whether a saved session's page offers its attempts: its workout is this iPhone's and energy may be written.
    nonisolated func offersAttempts(of activity: UUID, _ service: any HealthService) -> Bool {
        guard store.maySaveEnergy, let state = try? memory.read(service.partition), state.isOn else {
            return false
        }
        return state.records[activity]?.status == .saved
    }

    /// The count the climber gave for `activity`, on its page or as it ended.
    nonisolated func counted(_ activity: UUID, _ service: any HealthService) -> Int? {
        guard let state = try? memory.read(service.partition) else {
            return nil
        }
        return state.counted?[activity] ?? state.ended.last(where: { $0.activity == activity })?.attempts
    }

    /// The climber's count for a saved session, from its page: its workout is written again with the new estimate on
    /// the next run. Not saved by this iPhone, only the count is kept.
    nonisolated func rewrite(_ activity: UUID, attempts: Int, _ service: any HealthService) throws {
        try memory.update(service.partition) { state in
            var counted = state.counted ?? [:]
            counted[activity] = max(0, attempts)
            state.counted = counted
            if state.records[activity]?.status == .saved {
                state.records[activity]?.version += 1
            }
        }
    }
}
