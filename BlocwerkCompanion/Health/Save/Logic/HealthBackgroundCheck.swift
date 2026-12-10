import Foundation

/// What a change of workouts in Health sets off: the same run as when the app opens, so that a Watch workout arriving
/// after Blocwerk wrote its own removes Blocwerk's, also while the app is closed.
struct HealthBackgroundCheck: Sendable {
    let saver: HealthSaver
    /// The signed-in account's instance; nil when it cannot be reached without the climber (signed out, Face ID lock).
    let service: @Sendable () async -> (any HealthService)?

    /// Runs the check, then calls `done` in every case: HealthKit stops waking the app once it has waited for it three
    /// times in vain. A failed run is tried again on the next change or when the app opens.
    func changed(error: (any Error)?, done: @escaping @Sendable () -> Void) async {
        defer { done() }
        guard error == nil, let service = await service() else {
            return
        }
        _ = try? await saver.run(service)
    }
}
