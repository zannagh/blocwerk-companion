import Foundation

/// The estimated energy written with a workout, so that a session counts toward the Move ring.
extension HealthSaver {
    /// The estimate for `activity` over `span`; nil while Health does not let energy be written. The attempts are the
    /// higher of the ones logged and the climber's own count (`ClimbingEnergyEstimate.attempts`); the boulders listed
    /// are a floor for a session whose logged attempts are not known.
    func energy(for activity: HealthSyncActivity, over span: DateInterval, _ state: HealthSaveState) async -> Double? {
        guard store.maySaveEnergy else {
            return nil
        }
        let ended = state.ended.last(where: { $0.became(activity) })
        let logged = max(ended?.logged ?? 0, activity.boulderCount ?? 0)
        let attempts = ClimbingEnergyEstimate.attempts(logged: logged, entered: ended?.attempts)
        let fromHealth = await bodyMassInHealth()
        let kilograms = HealthBodyWeight.resolve(health: fromHealth, entered: weight())
        return ClimbingEnergyEstimate.kilocalories(attempts: attempts, session: span.duration, kilograms: kilograms)
    }

    nonisolated func bodyMassInHealth() async -> Double? {
        guard store.isAvailable else {
            return nil
        }
        return try? await store.bodyMass()
    }

    /// Keeps the climber's count of attempts with the session it ended here; a later edit's new version uses it too.
    nonisolated func noteAttempts(_ attempts: Int, of session: HealthEndedSession, _ service: any HealthService) throws {
        try memory.update(service.partition) { state in
            if let index = state.ended.lastIndex(where: { $0.isSame(as: session) }) {
                state.ended[index].attempts = attempts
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
