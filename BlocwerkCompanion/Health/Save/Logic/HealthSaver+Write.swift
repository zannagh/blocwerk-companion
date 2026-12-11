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
                Self.log.error("Writing an activity failed: \(error.localizedDescription, privacy: .public)")
                run.outcomes[activity.id] = .failed(HealthSaveOutcome.text(for: error))
                failure = failure ?? error
            }
        }
        noteElsewhere(&run)
        if let failure {
            throw failure
        }
    }

    /// Whether overlaps would be seen: Apple does not say if reading was refused, so without any other workout in
    /// Health nothing is written at all, neither added nor edited.
    func seesOverlaps() async throws -> Bool {
        try await store.showsOtherWorkouts()
    }

    private func write(_ activity: HealthSyncActivity, _ run: inout HealthSaveRun, _ mayAdd: inout Bool?) async throws {
        let span: DateInterval
        switch run.step(activity) {
        case .skip: return
        case .wait(let due):
            run.outcomes[activity.id] = .waiting(due)
            return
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
                run.outcomes[activity.id] = .notSaved(.deletedInHealth)
            } else if try await mayWrite(&mayAdd) {
                try await edit(workout, to: span, activity, state, &run)
                run.outcomes[activity.id] = .saved
            } else {
                run.outcomes[activity.id] = .keptNotUpdated
            }
            return
        }
        // A workout found in Health is kept in step, but only a session ended here is ever added.
        if let hold = hold(activity, span, state, deleted: deleted, run) {
            run.outcomes[activity.id] = .notSaved(hold)
            return
        }
        guard try await mayWrite(&mayAdd) else {
            run.outcomes[activity.id] = .notSaved(.cantSeeOthers)
            return
        }
        let version = max(activity.revision, (state.records[activity.id]?.version ?? -1) + 1)
        try await save(activity, span, version: version, &run)
        run.outcomes[activity.id] = .saved
    }

    /// Asked once per run, before anything is written.
    private func mayWrite(_ mayAdd: inout Bool?) async throws -> Bool {
        if mayAdd == nil {
            mayAdd = try await seesOverlaps()
        }
        return mayAdd == true
    }

    /// Why a session with no workout yet is not added, if it is not.
    private func hold(
        _ activity: HealthSyncActivity, _ span: DateInterval, _ state: HealthSaveState, deleted: Bool, _ run: HealthSaveRun
    ) -> HealthSaveHold? {
        if !state.endedHere(activity) {
            return .notEndedHere
        }
        if span.start < run.since || span.start < run.from {
            return .beforeSwitchOn
        }
        if deleted {
            return .deletedInHealth
        }
        if HealthSavePlan.overlaps(span, run.others) {
            return .otherWorkout
        }
        return coveredByOwn(span, run) ? .ownWorkout : nil
    }

    /// Sessions another device, the web or a lost answer ended: said, so that their absence is never a mystery.
    private func noteElsewhere(_ run: inout HealthSaveRun) {
        for activity in run.elsewhere {
            if case .write(let span) = run.step(activity), span.start >= run.since {
                run.outcomes[activity.id] = .notSaved(.notEndedHere)
            }
        }
    }

    private func edit(
        _ workout: HealthOwnWorkout, to span: DateInterval, _ activity: HealthSyncActivity, _ state: HealthSaveState,
        _ run: inout HealthSaveRun
    ) async throws {
        // A noted version above the workout's asks for a new one: the climber counted the attempts after it was written.
        let noted = state.records[activity.id]?.version ?? 0
        guard HealthSavePlan.sameTimes(workout, span), noted <= workout.version else {
            let used = max(workout.version, noted)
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

    /// A new version gets the energy estimated now; the old version's goes with it.
    private func save(_ activity: HealthSyncActivity, _ span: DateInterval, version: Int, _ run: inout HealthSaveRun) async throws {
        let sync = run.syncID(activity.id)
        let state = try memory.read(run.service.partition)
        let kcal = try await energy(for: activity, over: span, state, &run)
        do {
            try await store.save(HealthWorkoutDraft(
                sync: sync, version: version, start: span.start, end: span.end, device: run.device, energy: kcal))
        } catch {
            // HealthKit may have kept the energy of a workout it then dropped: it would replace the kept version's.
            if kcal != nil {
                try? await store.deleteEnergy(of: sync, version: version)
            }
            throw error
        }
        let stored = try await store.ownWorkouts(in: span).filter { $0.sync == sync }
        // Not readable while the phone is locked: the next run finds it by its mark.
        guard let newest = stored.max(by: { $0.version < $1.version }), newest.version >= version else {
            return
        }
        try remember(newest, in: run)
        // Not when a newer version was asked for meanwhile: its estimate is still to be written.
        if newest.version == version, let kcal {
            try memory.update(run.service.partition) { state in
                if state.records[activity.id]?.version == version {
                    state.records[activity.id]?.energy = Int(kcal.rounded())
                }
            }
        }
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

    /// Notes a workout as saved, unless the climber deleted it. The rating and energy noted stay only with their own
    /// version. A higher version noted is kept: the climber's count asked for it after this one was begun.
    private func remember(_ workout: HealthOwnWorkout, in run: HealthSaveRun) throws {
        let id = workout.sync.activity
        let known = try memory.read(run.service.partition).records[id]
        guard Self.remembered(workout, known) != known else {
            return
        }
        try memory.update(run.service.partition) { state in
            if let record = Self.remembered(workout, state.records[id]) {
                state.records[id] = record
            }
        }
    }

    /// The record noting `workout` over `known`; `known` itself when the climber deleted it.
    static func remembered(_ workout: HealthOwnWorkout, _ known: HealthSaveRecord?) -> HealthSaveRecord? {
        guard known?.status != .deletedByUser else {
            return known
        }
        let same = known?.version == workout.version
        let version = max(workout.version, known?.status == .saved ? known?.version ?? 0 : 0)
        return HealthSaveRecord(
            status: .saved, version: version, start: workout.start, effort: same ? known?.effort : nil,
            energy: same ? known?.energy : nil, device: workout.device)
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
