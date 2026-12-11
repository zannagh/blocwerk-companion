import Foundation

/// The estimated energy written with a workout, so that a session counts toward the Move ring.
extension HealthSaver {
    /// The estimate for `activity` over `span`; nil while Health does not let energy be written. The attempts are the
    /// higher of the ones logged and the climber's own count (`ClimbingEnergyEstimate.attempts`); the boulders listed
    /// are a floor for a session whose logged attempts are not known.
    /// Throws when Health cannot say the weight now (the phone is locked): the workout then waits for the next run. The
    /// weight is read once per run, and so is that failure: the run's other workouts wait without asking again.
    func energy(
        for activity: HealthSyncActivity, over span: DateInterval, _ state: HealthSaveState, _ run: inout HealthSaveRun
    ) async throws -> Double? {
        guard store.maySaveEnergy else {
            return nil
        }
        let ended = state.ended.last(where: { $0.became(activity) })
        let logged = max(ended?.logged ?? 0, activity.boulderCount ?? 0)
        let attempts = ClimbingEnergyEstimate.attempts(logged: logged, entered: state.entered(activity))
        let fromHealth = try await bodyMass(&run)
        let kilograms = HealthBodyWeight.resolve(health: fromHealth, entered: weight())
        return ClimbingEnergyEstimate.kilocalories(attempts: attempts, session: span.duration, kilograms: kilograms)
    }

    /// The weight in Health, or why it cannot be read, as first asked in this run.
    private func bodyMass(_ run: inout HealthSaveRun) async throws -> Double? {
        if let read = run.bodyMass {
            return try read.get()
        }
        guard store.isAvailable else {
            return nil
        }
        do {
            let kilograms = try await store.bodyMass()
            run.bodyMass = .success(kilograms)
            return kilograms
        } catch {
            run.bodyMass = .failure(error)
            throw error
        }
    }

    nonisolated func bodyMassInHealth() async -> Double? {
        guard store.isAvailable else {
            return nil
        }
        return try? await store.bodyMass()
    }

    /// Keeps the climber's count of attempts with the session it ended here, at once; a later edit's new version uses
    /// it too. Its workout already saved, the next version noted makes the next run write it again with the new
    /// estimate. That version is asked for in the returned task, which waits for a run that is writing (its noted version
    /// would cover this one), so the caller need not; the ask is noted with the count, so that a task cut off by the app
    /// being closed, or failing, leaves it to the next run.
    @discardableResult
    nonisolated func noteAttempts(
        _ attempts: Int, of session: HealthEndedSession, _ service: any HealthService
    ) throws -> Task<Void, any Error> {
        try memory.update(service.partition) { state in
            if let index = state.ended.lastIndex(where: { $0.isSame(as: session) }) {
                state.ended[index].attempts = attempts
                state.ended[index].rewriteAsked = true
            }
        }
        return Task { try await self.alone { try self.takeUpRewrites(service) } }
    }

    /// The run's step for the asks `noteAttempts` noted and its task did not take up.
    func askNewVersions(_ run: inout HealthSaveRun) async throws {
        try takeUpRewrites(run.service)
    }

    /// Notes the next version of each saved workout whose count was given after it may have been written, and clears the
    /// asks; one not saved yet is written with the count anyway. Called alone: within a run, or after one.
    private nonisolated func takeUpRewrites(_ service: any HealthService) throws {
        guard try memory.read(service.partition).ended.contains(where: { $0.rewriteAsked == true }) else {
            return
        }
        try memory.update(service.partition) { state in
            for index in state.ended.indices where state.ended[index].rewriteAsked == true {
                if let id = state.ended[index].activity, state.records[id]?.status == .saved {
                    state.records[id]?.version += 1
                }
                state.ended[index].rewriteAsked = nil
            }
        }
    }

    /// The kcal written with `activity`'s workout, while it is saved.
    nonisolated func energy(of activity: UUID, _ service: any HealthService) -> Int? {
        guard let record = (try? memory.read(service.partition))?.records[activity], record.status == .saved else {
            return nil
        }
        return record.energy
    }

    /// Asks for the types a newer build added (energy, body weight) while saving is on; Apple's sheet shows only
    /// those, and what was answered before stays.
    func askForNewTypes(_ service: any HealthService) async throws {
        guard store.isAvailable, isOn(service) else {
            return
        }
        try await store.requestSaveAccess()
    }
}
