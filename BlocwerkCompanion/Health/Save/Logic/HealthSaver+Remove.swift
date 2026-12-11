import Foundation

/// Taking back what the app wrote. The record goes first: a workout missing afterwards must not look like one the
/// climber deleted.
extension HealthSaver {
    /// Leaves one workout per activity this iPhone ended: an edit may leave the earlier version behind.
    func tidy(_ run: inout HealthSaveRun) async throws {
        let mine = Set(run.activities.map { run.syncID($0.id) })
        let versions = Dictionary(grouping: run.own.filter { mine.contains($0.sync) }, by: \.sync)
        for (_, all) in versions where all.count > 1 {
            guard let newest = all.max(by: { $0.version < $1.version }) else {
                continue
            }
            for old in all where old.id != newest.id {
                try await store.delete(old)
                run.own.removeAll { $0.id == old.id }
            }
            try await dropStrayEfforts(of: newest)
        }
    }

    /// Ratings of an activity that belong to no workout but `kept`. HealthKit lets the app delete them only while it may
    /// write ratings; until then they stay, and a later run finds them again.
    func dropStrayEfforts(of kept: HealthOwnWorkout) async throws {
        do {
            try await store.deleteStrayEfforts(of: kept)
        } catch {
            if store.maySaveEffort {
                throw error
            }
        }
    }

    /// Written, and no longer in Health: the climber deleted it there. All are noted before anything is cleaned up, so
    /// a failed clean-up cannot leave one looking written. Returns them, for `dropDeleted`.
    func noteDeleted(_ run: HealthSaveRun) throws -> [UUID] {
        let missing = try memory.read(run.service.partition).records.filter { id, record in
            record.status == .saved && record.start >= run.from && run.workout(id) == nil && run.owns(id)
        }.keys
        guard !missing.isEmpty else {
            return []
        }
        try memory.update(run.service.partition) { state in
            for id in missing {
                state.records[id]?.status = .deletedByUser
            }
        }
        return Array(missing)
    }

    /// The rating can outlive the workout the climber deleted.
    func dropDeleted(_ ids: [UUID], _ run: HealthSaveRun) async throws {
        try await HealthSaveRun.each(ids) { try await store.deleteAll(run.syncID($0)) }
    }

    /// Activities that are no longer on the instance. Only ones this iPhone wrote for this account, and only once the
    /// instance says so.
    func removeGone(_ run: inout HealthSaveRun) async throws {
        let records = try memory.read(run.service.partition).records
        for (id, record) in records
        where record.start >= run.from && !run.listed.contains(id) && run.workout(id) != nil && run.owns(id) {
            if try await !run.service.hasActivity(id) {
                try await remove(id, &run)
            }
        }
    }

    /// Activities that are not a workout of their own any more, or that another source's workout now covers.
    func removeUnfit(_ run: inout HealthSaveRun) async throws {
        for activity in run.activities {
            guard let workout = run.workout(activity.id) else {
                continue
            }
            let written = DateInterval(start: workout.start, end: max(workout.start, workout.end))
            var unfit = HealthSavePlan.overlaps(written, run.others)
            switch run.step(activity) {
            case .skip: unfit = true
            case .write(let span): unfit = unfit || HealthSavePlan.overlaps(span, run.others)
            case .wait: break
            }
            if unfit {
                try await remove(activity.id, &run)
            }
        }
    }

    func remove(_ id: UUID, _ run: inout HealthSaveRun) async throws {
        guard let workout = run.workout(id) else {
            return
        }
        try memory.update(run.service.partition) { state in
            let version = max(workout.version, state.records[id]?.version ?? 0)
            // What the climber deleted stays deleted.
            let status = state.records[id]?.status == .deletedByUser ? HealthSaveRecordStatus.deletedByUser : .removed
            state.records[id] = HealthSaveRecord(status: status, version: version, start: workout.start)
        }
        // Also when deleting fails half way: this run must not note it as saved again.
        run.forget(id)
        try await store.deleteAll(workout.sync)
    }
}
