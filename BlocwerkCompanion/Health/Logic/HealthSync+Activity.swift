import Foundation

/// One activity's page: what Health offers for it, Undo, and picking a workout by hand.
extension HealthSync {
    func offer(for id: UUID, _ service: any HealthService) async throws -> HealthOffer {
        guard let since = try await window(service),
              let activity = try await service.activities(since: since).first(where: { $0.id == id })
        else {
            return .nothing
        }
        if activity.usesHealth {
            return .applied
        }
        if activity.durationIsManual {
            return .nothing
        }
        let found = WorkoutMatcher.candidates(for: activity, in: try await workouts(from: since))
        return found.isEmpty ? .noWorkout : .choices(found)
    }

    /// Gives the activity its earlier length back and remembers the workouts behind the removed times.
    func undo(_ id: UUID, _ service: any HealthService) async throws {
        if let since = try await window(service),
           let activity = try await service.activities(since: since).first(where: { $0.id == id }), activity.usesHealth {
            let behind = try await workouts(from: since).filter { $0.start < activity.end && $0.end > activity.start }
            try memory.update(service.partition) { $0.declined.formUnion(behind.map(\.id)) }
        }
        try memory.update(service.partition) { $0.picked?[id] = nil }
        try await service.clearTime(id)
    }

    /// A pick by hand stays: later runs follow these workouts and no others.
    func use(_ span: WorkoutSpan, for id: UUID, _ service: any HealthService) async throws -> HealthSendResult {
        guard let since = try await window(service),
              let activity = try await service.activities(since: since).first(where: { $0.id == id })
        else {
            return .refused("")
        }
        try memory.update(service.partition) { $0.declined.subtract(span.workoutIds) }
        var result = try await send(WorkoutMatcher.update(activity, span), span, to: service)
        if result == .refused("stale"),
           let fresh = try await service.activities(since: since).first(where: { $0.id == id }) {
            result = try await send(WorkoutMatcher.update(fresh, span), span, to: service)
        }
        if result == .saved {
            try memory.update(service.partition) {
                $0.picked = ($0.picked ?? [:]).merging([id: span.workoutIds]) { $1 }
            }
        }
        return result
    }
}
