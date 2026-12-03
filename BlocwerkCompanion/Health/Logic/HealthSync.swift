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
    private let now: @Sendable () -> Date

    init(
        source: any HealthWorkoutSource = HealthKitWorkoutSource(), memory: HealthMemory = HealthMemory(),
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.source = source
        self.memory = memory
        self.now = now
    }

    func status(_ service: any HealthService) async throws -> HealthStatus {
        guard source.isAvailable, let optIn = try await service.optIn() else {
            return .unavailable
        }
        return optIn.enabled && memory.read(service.partition).isOn ? .on : .off
    }

    func switchOn(_ service: any HealthService) async throws {
        try await source.requestAccess()
        _ = try await service.setOptIn(true)
        try memory.update(service.partition) { $0.isOn = true }
    }

    /// The instance deletes its Health times and ratings; Health itself is not touched.
    func switchOff(_ service: any HealthService) async throws {
        _ = try await service.setOptIn(false)
        try memory.update(service.partition) { $0 = HealthMemoryState() }
    }

    /// Applies the clear matches; returns how many activities changed.
    @discardableResult
    func run(_ service: any HealthService) async throws -> Int {
        guard let since = try await window(service) else {
            return 0
        }
        let activities = try await service.activities(since: since)
        let workouts = try await workouts(from: since)
        guard !activities.isEmpty, !workouts.isEmpty else {
            return 0
        }
        let open = try await service.openSessionStart()
        var changed = 0
        for match in WorkoutMatcher.updates(
            activities: activities, workouts: workouts, memory: memory.read(service.partition), openSessionStart: open) {
            if try await send(match.update, match.span, to: service) == .saved {
                changed += 1
            }
        }
        return changed
    }

    /// The start of what is looked at; nil when Health is off here or on the instance.
    func window(_ service: any HealthService) async throws -> Date? {
        guard source.isAvailable, memory.read(service.partition).isOn,
              let optIn = try await service.optIn(), optIn.enabled, let optedIn = optIn.since
        else {
            return nil
        }
        return max(optedIn.addingTimeInterval(-Self.before), now().addingTimeInterval(-Self.longest))
    }

    func workouts(from since: Date) async throws -> [HealthWorkout] {
        let start = since.addingTimeInterval(-86_400)
        return try await source.climbingWorkouts(in: DateInterval(start: start, end: max(start, now())))
    }

    func send(_ update: HealthTimeUpdate, _ span: WorkoutSpan, to service: any HealthService) async throws -> HealthSendResult {
        let result = try await service.setTime(update)
        if result == .saved, span.effort != nil, !span.effortUnreadable {
            try memory.update(service.partition) { $0.sentEfforts.formUnion(span.workoutIds) }
        }
        return result
    }
}
