import Foundation

/// Writing past workouts again with their energy: once for all of them, and for one session on demand.
extension HealthSaver {
    /// The most past workouts one run asks to write again: each takes several calls to Health, a new session waits
    /// behind them, and a run cut off by the app going to the background fails the rest.
    static let backfillBatch = 20

    /// Once energy may be written, asks for a new version of up to `backfillBatch` workouts `HealthEnergyBackfill`
    /// finds; the write step then replaces each with one that has its estimate, and later runs take the rest. Done
    /// once per account, when every workout of this iPhone's is known and none is left; a workout whose new version
    /// fails keeps its asked-for version and is written on a later run.
    func backfillEnergy(_ run: inout HealthSaveRun) async throws {
        let state = try memory.read(run.service.partition)
        guard store.maySaveEnergy, state.energyBackfilled != true else {
            return
        }
        let due = HealthEnergyBackfill.due(state, run)
        let batch = due.prefix(Self.backfillBatch)
        let isDone = batch.count == due.count && HealthEnergyBackfill.isCovered(state, run)
        try memory.update(run.service.partition) { state in
            for id in batch {
                state.records[id]?.version += 1
            }
            if isDone {
                state.energyBackfilled = true
            }
        }
        if !batch.isEmpty {
            Self.log.info("Writing \(batch.count) of \(due.count) earlier workouts again with their energy")
        }
    }

    /// Notes which listed activity each ended session became, where only one did, so that the session's page finds
    /// the count given as it ended just as the estimate does.
    func linkEnded(_ run: inout HealthSaveRun) async throws {
        let listed = run.activities + run.elsewhere
        let state = try memory.read(run.service.partition)
        guard state.links(listed) else {
            return
        }
        try memory.update(run.service.partition) { $0.link(listed) }
    }

    /// Whether a saved session's page offers its attempts: its workout is this iPhone's and energy may be written.
    /// While this iPhone's mark cannot be read (`HealthDeviceMark`), a marked workout cannot be told from another
    /// device's, so it is not offered, even if its session ended here: writing it again could replace the other
    /// device's, or lose the mark. An unmarked one of a session ended here still is. The page asks again after each run.
    nonisolated func offersAttempts(of activity: UUID, _ service: any HealthService) -> Bool {
        guard store.maySaveEnergy, let state = try? memory.read(service.partition), state.isOn else {
            return false
        }
        return HealthEnergyBackfill.isThisPhones(activity, state, device())
    }

    /// The count the climber gave for `activity`, on its page or as it ended.
    nonisolated func counted(_ activity: UUID, _ service: any HealthService) -> Int? {
        guard let state = try? memory.read(service.partition) else {
            return nil
        }
        return state.entered(activity)
    }

    /// The climber's count for a saved session, from its page: its workout is written again with the new estimate on
    /// the next run. Not this iPhone's, only the count is kept. Waits for a run that is writing: its noted version
    /// would cover the one asked for here.
    func rewrite(_ activity: UUID, attempts: Int, _ service: any HealthService) async throws {
        let device = device()
        try await alone {
            try self.memory.update(service.partition) { state in
                let mine = HealthEnergyBackfill.isThisPhones(activity, state, device)
                var counted = state.counted ?? [:]
                counted[activity] = max(0, attempts)
                state.counted = counted
                if mine {
                    state.records[activity]?.version += 1
                }
            }
        }
    }
}
