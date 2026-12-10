import Foundation

/// What one run works on: the instance's activities and this account's workouts in Health.
struct HealthSaveRun: Sendable {
    let service: any HealthService
    let since: Date
    /// Nothing that began before it is judged.
    let from: Date
    let now: Date
    let openSessionStart: Date?
    /// The listed activities this iPhone ended: the only ones it writes or keeps in step.
    let activities: [HealthSyncActivity]
    /// Every activity the instance listed.
    let listed: Set<UUID>
    /// Other sources' climbing workouts: any time they share with a session makes it a duplicate. Workouts of other
    /// kinds (a walk to the gym, a run before) never count.
    let others: [DateInterval]
    /// Everything this app wrote in the time looked at, for any account and instance.
    var own: [HealthOwnWorkout]

    static func load(
        _ service: any HealthService, _ store: any HealthWorkoutStore, since: Date, state: HealthSaveState, now: Date
    ) async throws -> HealthSaveRun {
        let oldest = state.records.values.filter { $0.status == .saved }.map(\.start).min() ?? since
        let from = max(min(since, oldest), now.addingTimeInterval(-HealthSaver.longest))
        let looked = DateInterval(start: from.addingTimeInterval(-2 * 86_400), end: now.addingTimeInterval(86_400))
        let activities = try await service.activities(since: from.addingTimeInterval(-86_400))
        return HealthSaveRun(
            service: service, since: since, from: from, now: now,
            openSessionStart: try await service.openSessionStart(), activities: activities.filter(state.endedHere),
            listed: Set(activities.map(\.id)),
            others: duplicates(try await store.otherWorkouts(in: looked)), own: try await store.ownWorkouts(in: looked))
    }

    static func duplicates(_ others: [HealthOtherWorkout]) -> [DateInterval] {
        others.filter(\.isClimbing).map(\.interval)
    }

    func syncID(_ activity: UUID) -> HealthSyncID {
        HealthSyncID(instance: service.instanceKey, activity: activity)
    }

    /// When the earliest session that is still too fresh can be looked at again.
    var nextLook: Date? {
        activities.compactMap { activity in
            if case .wait(let due) = step(activity) {
                return due
            }
            return nil
        }.min()
    }

    func step(_ activity: HealthSyncActivity) -> HealthSaveStep {
        HealthSavePlan.step(for: activity, now: now, openSessionStart: openSessionStart)
    }

    /// The newest version of an activity's workout.
    func workout(_ activity: UUID) -> HealthOwnWorkout? {
        own.filter { $0.sync == syncID(activity) }.max { $0.version < $1.version }
    }

    mutating func forget(_ activity: UUID) {
        let sync = syncID(activity)
        own.removeAll { $0.sync == sync }
    }

    /// Runs `work` for each element even when one fails; throws the first failure afterwards.
    static func each<Element>(_ elements: [Element], _ work: (Element) async throws -> Void) async throws {
        var failure: (any Error)?
        for element in elements {
            do {
                try await work(element)
            } catch {
                failure = failure ?? error
            }
        }
        if let failure {
            throw failure
        }
    }
}
