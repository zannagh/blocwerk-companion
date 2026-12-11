import Foundation
@testable import Blocwerk

/// Apple Health in memory. By default a newer version is added beside the older one, the worse of what HealthKit may do.
final class FakeHealthWorkoutStore: HealthWorkoutStore, @unchecked Sendable {
    var isAvailable = true
    var maySave = true
    var maySaveEffort = true
    var maySaveEnergy = true
    /// The newest body weight in Health, in kg.
    var healthWeight: Double?
    /// Health cannot be read for the weight now.
    var failsWeight = false
    /// The workout fails after its energy was kept, which then stays behind.
    var failsAfterEnergy = false
    var replacesOlder = false
    /// The phone is locked: nothing can be read or written.
    var isLocked = false
    /// The phone locks as the workout is finished: saved, but nothing can be read any more.
    var locksAfterSaving = false
    var failsSaving = false
    /// Saves that still succeed before every later one fails; nil for no limit.
    var savesLeft: Int?
    /// Called as a workout is being saved, while the run waits on Health.
    var duringSave: (() -> Void)?
    var failsEffort = false
    var failsDeleting = false
    /// Only deleting this workout fails.
    var failsDeletingSync: HealthSyncID?
    var readingRefused = false
    var others: [HealthOtherWorkout] = []
    var own: [HealthOwnWorkout] = []
    /// This app's ratings, each related to one workout version; deleting a workout leaves its rating here.
    var ratings: [FakeHealthRating] = []
    /// Ratings whose workout the climber deleted in Health: they are left behind.
    var leftRatings: Set<HealthSyncID> = []
    private(set) var saves: [HealthWorkoutDraft] = []
    private(set) var efforts: [Int?] = []
    /// This app's energy samples, each written with one workout version.
    private(set) var energy: [(sync: HealthSyncID, version: Int, kilocalories: Double)] = []
    private(set) var accessRequests = 0
    /// How often the body weight was read.
    private(set) var weightReads = 0

    func requestSaveAccess() async throws {
        accessRequests += 1
    }

    func bodyMass() async throws -> Double? {
        weightReads += 1
        try check(isLocked || failsWeight)
        return healthWeight
    }

    func showsOtherWorkouts() async throws -> Bool {
        try check(isLocked)
        return !readingRefused && !others.isEmpty
    }

    func otherWorkouts(in interval: DateInterval) async throws -> [HealthOtherWorkout] {
        try check(isLocked)
        return readingRefused ? [] : others.filter { $0.start < interval.end && $0.end > interval.start }
    }

    func ownWorkouts(in interval: DateInterval?) async throws -> [HealthOwnWorkout] {
        try check(isLocked)
        let found = own.filter { workout in interval.map { workout.start < $0.end && workout.end > $0.start } ?? true }
            .map { workout in
                var seen = workout
                seen.hasStrayEfforts = ratings.contains { $0.sync == workout.sync && $0.workout != workout.id }
                return seen
            }
        // Lets a second run in, if runs were not kept apart.
        try await Task.sleep(for: .milliseconds(5))
        return found
    }

    func save(_ draft: HealthWorkoutDraft) async throws {
        if let duringSave {
            duringSave()
            try await Task.sleep(for: .milliseconds(20))
        }
        try check(isLocked || failsSaving || savesLeft == 0)
        savesLeft = savesLeft.map { $0 - 1 }
        if let kilocalories = draft.energy {
            if replacesOlder {
                energy.removeAll { $0.sync == draft.sync && $0.version < draft.version }
            }
            energy.append((draft.sync, draft.version, kilocalories))
        }
        try check(failsAfterEnergy)
        saves.append(draft)
        if replacesOlder {
            own.removeAll { $0.sync == draft.sync && $0.version < draft.version }
        }
        own.append(HealthOwnWorkout(
            id: UUID(), sync: draft.sync, version: draft.version, start: draft.start, end: draft.end, device: draft.device))
        isLocked = locksAfterSaving
    }

    func setEffort(_ effort: Int?, of workout: HealthOwnWorkout) async throws {
        try check(isLocked || failsEffort)
        efforts.append(effort)
        if let index = own.firstIndex(where: { $0.id == workout.id }) {
            own[index].effort = effort
        }
        ratings.removeAll { $0.sync == workout.sync }
        if let effort {
            ratings.append(FakeHealthRating(sync: workout.sync, workout: workout.id, effort: effort))
        }
    }

    func delete(_ workout: HealthOwnWorkout) async throws {
        try check(isLocked || failsDeleting)
        own.removeAll { $0.id == workout.id }
        if maySaveEnergy {
            energy.removeAll { $0.sync == workout.sync && $0.version == workout.version }
        }
    }

    func deleteStrayEfforts(of workout: HealthOwnWorkout) async throws {
        try check(isLocked || failsDeleting || !maySaveEffort)
        ratings.removeAll { $0.sync == workout.sync && $0.workout != workout.id }
    }

    func deleteEnergy(of sync: HealthSyncID, version: Int?) async throws {
        try check(isLocked || failsDeleting)
        if maySaveEnergy {
            energy.removeAll { $0.sync == sync && (version == nil || $0.version == version) }
        }
    }

    func deleteAll(_ sync: HealthSyncID) async throws {
        try check(isLocked || failsDeleting || failsDeletingSync == sync)
        own.removeAll { $0.sync == sync }
        ratings.removeAll { $0.sync == sync }
        leftRatings.remove(sync)
        if maySaveEnergy {
            energy.removeAll { $0.sync == sync }
        }
    }

    /// The climber deletes a workout in Health; its rating stays.
    func climberDeletes(_ sync: HealthSyncID) {
        if own.contains(where: { $0.sync == sync && $0.effort != nil }) {
            leftRatings.insert(sync)
        }
        own.removeAll { $0.sync == sync }
    }

    private func check(_ fails: Bool) throws {
        if fails {
            throw CocoaError(.fileReadNoPermission)
        }
    }
}
