import Foundation

/// The workouts this iPhone wrote before their energy was estimated: once energy may be written, each is written again
/// with it, so that past sessions count toward the Move ring too.
enum HealthEnergyBackfill {
    /// The activities whose workout is to be written again; none once the backfill was done.
    static func due(_ state: HealthSaveState, _ run: HealthSaveRun) -> [UUID] {
        guard state.energyBackfilled != true else {
            return []
        }
        return run.activities.filter { isDue($0, state, run) }.map(\.id)
    }

    /// Saved by this iPhone without energy, still in Health as written, and with attempts to estimate from. Only this
    /// app's own workouts are ever looked at: another source's never has a sync mark of Blocwerk's.
    static func isDue(_ activity: HealthSyncActivity, _ state: HealthSaveState, _ run: HealthSaveRun) -> Bool {
        guard case .write = run.step(activity), let record = state.records[activity.id], record.status == .saved,
              record.energy == nil, let workout = run.workout(activity.id), record.version <= workout.version
        else {
            return false
        }
        return isThisPhones(workout, activity, state, run) && attempts(activity, state) > 0
    }

    /// Marked by this iPhone, or unmarked (an older build) and of a session ended here.
    static func isThisPhones(
        _ workout: HealthOwnWorkout, _ activity: HealthSyncActivity, _ state: HealthSaveState, _ run: HealthSaveRun
    ) -> Bool {
        HealthSaveRun.isMine(workout, run.service, run.device) || (workout.device == nil && state.endedHere(activity))
    }

    /// Whether every workout of this iPhone's that may still be written again is known: each has a record (none after
    /// a reinstall, until a run notes it) and a session that is over. Sessions never written (`skip`) do not count.
    static func isCovered(_ state: HealthSaveState, _ run: HealthSaveRun) -> Bool {
        run.activities.allSatisfy { activity in
            guard let workout = run.workout(activity.id), isThisPhones(workout, activity, state, run) else {
                return true
            }
            switch run.step(activity) {
            case .skip: return true
            case .wait: return false
            case .write: return state.records[activity.id] != nil
            }
        }
    }

    /// Whether the saved workout of `activity` is this iPhone's, as last noted: marked with `device`, or unmarked and
    /// of a session ended here.
    static func isThisPhones(_ activity: UUID, _ state: HealthSaveState, _ device: String?) -> Bool {
        guard let record = state.records[activity], record.status == .saved else {
            return false
        }
        if let mark = record.device {
            return mark == device
        }
        return state.ended.contains { $0.activity == activity }
    }

    /// The attempts known for a session: logged, listed as boulders, or counted by the climber.
    static func attempts(_ activity: HealthSyncActivity, _ state: HealthSaveState) -> Int {
        let logged = state.ended.last(where: { $0.became(activity) })?.logged ?? 0
        return max(logged, activity.boulderCount ?? 0, state.entered(activity) ?? 0)
    }
}
