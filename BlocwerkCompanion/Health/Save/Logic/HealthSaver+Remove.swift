import Foundation

/// Taking back what the app wrote. The record goes first: a workout missing afterwards must not look like one the
/// climber deleted.
extension HealthSaver {
    /// Leaves one workout per activity: an edit may leave the earlier version behind.
    func tidy(_ run: inout HealthSaveRun) async throws {
        let versions = Dictionary(grouping: run.own.filter { $0.sync.instance == run.service.instanceKey }, by: \.sync)
        for (_, all) in versions where all.count > 1 {
            let newest = all.max { $0.version < $1.version }
            for old in all where old.id != newest?.id {
                try await store.delete(old)
                run.own.removeAll { $0.id == old.id }
            }
        }
    }

    /// Written, and no longer in Health: the climber deleted it there.
    func forgetDeleted(_ run: inout HealthSaveRun) async throws {
        let current = run
        let missing = try memory.read(run.service.partition).records.filter { id, record in
            record.status == .saved && record.start >= current.from && current.workout(id) == nil
        }
        for id in missing.keys {
            try memory.update(run.service.partition) { $0.records[id]?.status = .deletedByUser }
            // The rating can outlive the workout.
            try await store.deleteAll(run.syncID(id))
        }
    }

    /// Activities that are no longer on the instance. Only ones this account wrote, and only once the instance says so.
    func removeGone(_ run: inout HealthSaveRun) async throws {
        let listed = Set(run.activities.map(\.id))
        let records = try memory.read(run.service.partition).records
        for (id, record) in records where record.start >= run.from && !listed.contains(id) && run.workout(id) != nil {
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

    private func remove(_ id: UUID, _ run: inout HealthSaveRun) async throws {
        guard let workout = run.workout(id) else {
            return
        }
        try memory.update(run.service.partition) { state in
            let version = max(workout.version, state.records[id]?.version ?? 0)
            state.records[id] = HealthSaveRecord(status: .removed, version: version, start: workout.start)
        }
        // Also when deleting fails half way: this run must not note it as saved again.
        run.forget(id)
        try await store.deleteAll(workout.sync)
    }
}
