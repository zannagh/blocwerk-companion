import Foundation
@testable import Blocwerk

/// Apple Health in memory. By default a newer version is added beside the older one, the worse of what HealthKit may do.
final class FakeHealthWorkoutStore: HealthWorkoutStore, @unchecked Sendable {
    var isAvailable = true
    var maySave = true
    var maySaveEffort = true
    var replacesOlder = false
    /// The phone is locked: nothing can be read or written.
    var isLocked = false
    /// The phone locks as the workout is finished: saved, but nothing can be read any more.
    var locksAfterSaving = false
    var failsSaving = false
    var failsEffort = false
    var failsDeleting = false
    var readingRefused = false
    var others: [DateInterval] = []
    var own: [HealthOwnWorkout] = []
    private(set) var saves: [HealthWorkoutDraft] = []
    private(set) var efforts: [Int?] = []
    private(set) var accessRequests = 0

    func requestSaveAccess() async throws {
        accessRequests += 1
    }

    func showsOtherWorkouts() async throws -> Bool {
        try check(isLocked)
        return !readingRefused && !others.isEmpty
    }

    func otherWorkouts(in interval: DateInterval) async throws -> [DateInterval] {
        try check(isLocked)
        return readingRefused ? [] : others.filter { $0.start < interval.end && $0.end > interval.start }
    }

    func ownWorkouts(in interval: DateInterval?) async throws -> [HealthOwnWorkout] {
        try check(isLocked)
        let found = own.filter { workout in interval.map { workout.start < $0.end && workout.end > $0.start } ?? true }
        // Lets a second run in, if runs were not kept apart.
        try await Task.sleep(for: .milliseconds(5))
        return found
    }

    func save(_ draft: HealthWorkoutDraft) async throws {
        try check(isLocked || failsSaving)
        saves.append(draft)
        if replacesOlder {
            own.removeAll { $0.sync == draft.sync && $0.version < draft.version }
        }
        own.append(HealthOwnWorkout(id: UUID(), sync: draft.sync, version: draft.version, start: draft.start, end: draft.end))
        isLocked = locksAfterSaving
    }

    func setEffort(_ effort: Int?, of workout: HealthOwnWorkout) async throws {
        try check(isLocked || failsEffort)
        efforts.append(effort)
        if let index = own.firstIndex(where: { $0.id == workout.id }) {
            own[index].effort = effort
        }
    }

    func delete(_ workout: HealthOwnWorkout) async throws {
        try check(isLocked || failsDeleting)
        own.removeAll { $0.id == workout.id }
    }

    func deleteAll(_ sync: HealthSyncID) async throws {
        try check(isLocked || failsDeleting)
        own.removeAll { $0.sync == sync }
    }

    private func check(_ fails: Bool) throws {
        if fails {
            throw CocoaError(.fileReadNoPermission)
        }
    }
}
