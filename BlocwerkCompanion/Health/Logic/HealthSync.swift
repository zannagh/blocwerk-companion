import Foundation

/// Matches this iPhone's climbing workouts to the instance's activities. It runs when the app opens or comes back and
/// after a session ends, and looks back far enough to pick up yesterday's visit. It never removes anything by itself:
/// an unreadable or empty Health changes nothing.
actor HealthSync {
    /// How far back before opting in, and at most in all.
    static let before: TimeInterval = 48 * 3_600
    static let longest: TimeInterval = 14 * 86_400

    static let shared = HealthSync()

    let source: any HealthWorkoutSource
    let memory: HealthMemory
    let now: @Sendable () -> Date
    private var lastSwitch: Task<Void, Never>?

    init(
        source: any HealthWorkoutSource = HealthKitWorkoutSource(), memory: HealthMemory = HealthMemory(),
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.source = source
        self.memory = memory
        self.now = now
    }

    /// One change of the switch at a time, so a delayed switch-off cannot reach the instance after a switch-on.
    func inTurn<Value: Sendable>(_ work: @escaping @Sendable () async throws -> Value) async throws -> Value {
        let before = lastSwitch
        let task = Task {
            await before?.value
            return try await work()
        }
        lastSwitch = Task { _ = try? await task.value }
        return try await task.value
    }

    /// Applies the clear matches; returns how many activities changed. An activity that changed meanwhile is read
    /// again and sent once more.
    @discardableResult
    func run(_ service: any HealthService) async throws -> Int {
        try await finishSwitchOff(service)
        guard let since = try await window(service) else {
            return 0
        }
        let first = try await apply(service, since: since, only: nil)
        guard !first.stale.isEmpty else {
            return first.changed
        }
        return first.changed + (try await apply(service, since: since, only: first.stale)).changed
    }

    private func apply(
        _ service: any HealthService, since: Date, only: Set<UUID>?
    ) async throws -> (changed: Int, stale: Set<UUID>) {
        let activities = try await service.activities(since: since)
        try pruneRefused(service.partition, keeping: activities)
        let workouts = try await workouts(from: since)
        guard !activities.isEmpty, !workouts.isEmpty else {
            return (0, [])
        }
        let open = try await service.openSessionStart()
        var changed = 0
        var stale: Set<UUID> = []
        for match in WorkoutMatcher.updates(
            activities: activities, workouts: workouts, memory: memory.read(service.partition), openSessionStart: open) {
            let id = match.update.activityId
            let signature = match.update.signature(among: activities)
            let state = memory.read(service.partition)
            // Switched off during the run.
            guard state.isOn else {
                break
            }
            guard only?.contains(id) ?? true, state.refused?[id] != signature else {
                continue
            }
            switch try await send(match.update, match.span, to: service) {
            case .saved:
                changed += 1
            case .refused("stale"):
                stale.insert(id)
            case .refused("notEnabled"):
                return (changed, [])
            case .refused:
                try memory.update(service.partition) { $0.refused = ($0.refused ?? [:]).merging([id: signature]) { $1 } }
            }
        }
        return (changed, stale)
    }

    /// Refusals of activities that are gone or older than what is looked at are of no more use.
    private func pruneRefused(_ partition: String, keeping activities: [HealthSyncActivity]) throws {
        let ids = Set(activities.map(\.id))
        guard memory.read(partition).refused?.keys.contains(where: { !ids.contains($0) }) == true else {
            return
        }
        try memory.update(partition) { $0.refused = $0.refused?.filter { ids.contains($0.key) } }
    }

    /// The start of what is looked at; nil when Health is off here or on the instance.
    func window(_ service: any HealthService) async throws -> Date? {
        guard source.isAvailable, memory.read(service.partition).isOn,
              let optIn = try await service.optIn(), optIn.enabled, let optedIn = optIn.since
        else {
            return nil
        }
        if memory.read(service.partition).optedIn != optedIn {
            try memory.update(service.partition) { $0.optedIn = optedIn }
        }
        return max(optedIn.addingTimeInterval(-Self.before), now().addingTimeInterval(-Self.longest))
    }

    func workouts(from since: Date) async throws -> [HealthWorkout] {
        let start = since.addingTimeInterval(-86_400)
        return try await source.climbingWorkouts(in: DateInterval(start: start, end: max(start, now())))
    }

    func send(_ update: HealthTimeUpdate, _ span: WorkoutSpan, to service: any HealthService) async throws -> HealthSendResult {
        let result = try await service.setTime(update)
        if result == .saved {
            try memory.update(service.partition) { state in
                state.refused?[update.activityId] = nil
                if span.effort != nil, !span.effortUnreadable {
                    state.sentEfforts.formUnion(span.workoutIds)
                }
            }
        }
        return result
    }
}
