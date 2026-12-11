import Foundation

/// What one run works on: the instance's activities and this account's workouts in Health.
struct HealthSaveRun: Sendable {
    let service: any HealthService
    let since: Date
    /// Nothing that began before it is judged.
    let from: Date
    let now: Date
    /// This device's mark (`HealthDeviceMark`), written on every workout it adds.
    let device: String?
    let openSessionStart: Date?
    /// The listed activities this iPhone ended, and the listed ones its own marked workouts for this instance belong to
    /// (after a reinstall it no longer knows which it ended): the only ones it writes (only those ended here) or keeps
    /// in step. Listed means this account's: the sync mark carries no account, so a workout of an activity the
    /// instance does not list is never taken for this account's.
    let activities: [HealthSyncActivity]
    /// The listed activities this iPhone neither ended nor keeps in step: shown as not saved, never written.
    let elsewhere: [HealthSyncActivity]
    /// Every activity the instance listed.
    let listed: Set<UUID>
    /// Activities whose ended session this iPhone noted by id, listed or not.
    let endedHere: Set<UUID>
    /// Other sources' climbing workouts: any time they share with a session makes it a duplicate. Workouts of other
    /// kinds (a walk to the gym, a run before) never count.
    let others: [DateInterval]
    /// Everything this app wrote in the time looked at, for any account and instance.
    var own: [HealthOwnWorkout]
    /// What this run did with each activity, kept for the climber to see.
    var outcomes: [UUID: HealthSaveOutcome] = [:]
    /// The newest body weight in Health, once asked for in this run (`.success(nil)`: none there), or why it could not
    /// be read.
    var bodyMass: Result<Double?, any Error>? = nil

    static func load(
        _ service: any HealthService, _ store: any HealthWorkoutStore, since: Date, state: HealthSaveState, now: Date,
        device: String?, recent: TimeInterval? = nil
    ) async throws -> HealthSaveRun {
        // `recent`: only the last stretch, for a check that must be quick.
        let from: Date
        if let recent {
            from = now.addingTimeInterval(-recent)
        } else {
            from = try await start(service, store, since: since, state: state, now: now, device: device)
        }
        let looked = DateInterval(start: from.addingTimeInterval(-2 * 86_400), end: now.addingTimeInterval(86_400))
        let activities = try await service.activities(since: from.addingTimeInterval(-86_400))
        let own = try await store.ownWorkouts(in: looked)
        let written = Set(own.filter { isMine($0, service, device) }.map(\.sync.activity))
        let kept = activities.filter { state.endedHere($0) || written.contains($0.id) }
        let keptIds = Set(kept.map(\.id))
        return HealthSaveRun(
            service: service, since: since, from: from, now: now, device: device,
            openSessionStart: try await service.openSessionStart(),
            activities: kept, elsewhere: activities.filter { !keptIds.contains($0.id) },
            listed: Set(activities.map(\.id)), endedHere: Set(state.ended.compactMap(\.activity)),
            others: duplicates(try await store.otherWorkouts(in: looked)), own: own)
    }

    /// Written by this device (its mark) for this instance (its hash): this device's even after a reinstall, while
    /// another iPhone or iPad sharing the Health data never takes it for its own.
    static func isMine(_ workout: HealthOwnWorkout, _ service: any HealthService, _ device: String?) -> Bool {
        guard let device else {
            return false
        }
        return workout.device == device && workout.sync.instance == service.instanceKey
    }

    /// Where judging starts: the oldest workout noted as written, at most a year back. With none noted (the memory is
    /// not in backups, so a reinstall starts without it), as far back as this device's own workouts for this instance
    /// go in Health, so that they are kept in step again.
    private static func start(
        _ service: any HealthService, _ store: any HealthWorkoutStore, since: Date, state: HealthSaveState, now: Date,
        device: String?
    ) async throws -> Date {
        let year = now.addingTimeInterval(-HealthSaver.longest)
        var oldest = state.records.values.filter { $0.status == .saved }.map(\.start).min()
        if oldest == nil, device != nil {
            let all = try await store.ownWorkouts(in: DateInterval(start: year, end: now.addingTimeInterval(86_400)))
            oldest = all.filter { isMine($0, service, device) }.map(\.start).min()
        }
        return max(min(since, oldest ?? since), year)
    }

    static func duplicates(_ others: [HealthOtherWorkout]) -> [DateInterval] {
        others.filter(\.isClimbing).map(\.interval)
    }

    /// Whether this iPhone may take a record's activity as its own: one it writes or keeps in step, or, when the
    /// instance no longer lists it, one it ended or whose workout carries its mark. A record left by a build that kept
    /// another device's workouts in step is never acted on.
    func owns(_ activity: UUID) -> Bool {
        if activities.contains(where: { $0.id == activity }) || endedHere.contains(activity) {
            return true
        }
        return workout(activity).map { Self.isMine($0, service, device) } ?? false
    }

    /// The outcomes with their activities' starts, as kept.
    var entries: [UUID: HealthSaveEntry] {
        var found: [UUID: HealthSaveEntry] = [:]
        for activity in activities + elsewhere {
            if let outcome = outcomes[activity.id] {
                found[activity.id] = HealthSaveEntry(start: activity.start, outcome: outcome)
            }
        }
        return found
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
