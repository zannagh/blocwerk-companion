import Foundation

/// Adding and editing workouts.
extension HealthSaver {
    func write(_ run: inout HealthSaveRun) async throws {
        var mayAdd: Bool?
        var failure: (any Error)?
        for activity in run.activities {
            do {
                try await write(activity, &run, &mayAdd)
            } catch {
                failure = failure ?? error
            }
        }
        if let failure {
            throw failure
        }
    }

    /// Whether overlaps would be seen: Apple does not say if reading was refused, so without any other workout in
    /// Health nothing is added unless the climber said there are none.
    func seesOverlaps(_ state: HealthSaveState) async throws -> Bool {
        if state.hasNoOtherWorkouts {
            return true
        }
        return try await store.showsOtherWorkouts()
    }

    private func write(_ activity: HealthSyncActivity, _ run: inout HealthSaveRun, _ mayAdd: inout Bool?) async throws {
        let span: DateInterval
        switch run.step(activity) {
        case .skip: return
        case .wait: return
        case .write(let found): span = found
        }
        // Signing out or switching off while this runs stops it here.
        let state = try memory.read(run.service.partition)
        guard state.isOn else {
            return
        }
        let deleted = state.records[activity.id]?.status == .deletedByUser
        if let workout = run.workout(activity.id) {
            // A copy of what the climber deleted, left by a cut-off removal: it goes again.
            if deleted {
                try await remove(activity.id, &run)
            } else {
                try await edit(workout, to: span, activity, state, &run)
            }
            return
        }
        // A workout found in Health is kept in step, but only a session ended here is ever added.
        guard state.endedHere(activity), span.start >= run.since, span.start >= run.from, !deleted,
              !HealthSavePlan.overlaps(span, run.others), !coveredByOwn(span, run)
        else {
            return
        }
        if mayAdd == nil {
            mayAdd = try await seesOverlaps(state)
        }
        if mayAdd == true {
            let version = max(activity.revision, (state.records[activity.id]?.version ?? -1) + 1)
            try await save(activity, span, version: version, &run)
        }
    }

    private func edit(
        _ workout: HealthOwnWorkout, to span: DateInterval, _ activity: HealthSyncActivity, _ state: HealthSaveState,
        _ run: inout HealthSaveRun
    ) async throws {
        guard HealthSavePlan.sameTimes(workout, span) else {
            let used = max(workout.version, state.records[activity.id]?.version ?? 0)
            try await save(activity, span, version: max(activity.revision, used + 1), &run)
            return
        }
        // Also takes in a workout whose writing was cut off before it was noted.
        try remember(workout, in: run)
        try await rate(workout, activity, in: run)
        if workout.hasStrayEfforts {
            try await dropStrayEfforts(of: workout)
        }
    }

    /// Another session written by this app, for another instance or account, at the same time.
    private func coveredByOwn(_ span: DateInterval, _ run: HealthSaveRun) -> Bool {
        HealthSavePlan.overlaps(span, run.own.map { DateInterval(start: $0.start, end: max($0.start, $0.end)) })
    }

    private func save(_ activity: HealthSyncActivity, _ span: DateInterval, version: Int, _ run: inout HealthSaveRun) async throws {
        let sync = run.syncID(activity.id)
        try await store.save(HealthWorkoutDraft(sync: sync, version: version, start: span.start, end: span.end, device: run.device))
        let stored = try await store.ownWorkouts(in: span).filter { $0.sync == sync }
        // Not readable while the phone is locked: the next run finds it by its mark.
        guard let newest = stored.max(by: { $0.version < $1.version }), newest.version >= version else {
            return
        }
        try remember(newest, in: run)
        let old = run.own.filter { $0.sync == sync && $0.id != newest.id }
        run.forget(activity.id)
        run.own.append(newest)
        for workout in old {
            try await store.delete(workout)
        }
        try await rate(newest, activity, in: run)
        // The earlier version's rating outlives it, also when the rating did not change or may not be written.
        try await dropStrayEfforts(of: newest)
    }

    /// Notes a workout as saved, unless the climber deleted it. The rating noted stays only with its own version.
    private func remember(_ workout: HealthOwnWorkout, in run: HealthSaveRun) throws {
        let id = workout.sync.activity
        let known = try memory.read(run.service.partition).records[id]
        guard known?.status != .deletedByUser else {
            return
        }
        let effort = known?.version == workout.version ? known?.effort : nil
        let record = HealthSaveRecord(status: .saved, version: workout.version, start: workout.start, effort: effort)
        if known != record {
            try memory.update(run.service.partition) { $0.records[id] = record }
        }
    }

    /// Sets the climber's rating. One this iPhone set that is gone from the workout was deleted in Health: it comes back
    /// only with another rating.
    private func rate(_ workout: HealthOwnWorkout, _ activity: HealthSyncActivity, in run: HealthSaveRun) async throws {
        let effort = HealthSavePlan.effort(of: activity)
        let id = activity.id
        guard store.maySaveEffort, let record = try memory.read(run.service.partition).records[id] else {
            return
        }
        if workout.effort != effort, !(workout.effort == nil && record.effort == effort) {
            try await store.setEffort(effort, of: workout)
        }
        if record.effort != effort {
            try memory.update(run.service.partition) { $0.records[id]?.effort = effort }
        }
    }
}
