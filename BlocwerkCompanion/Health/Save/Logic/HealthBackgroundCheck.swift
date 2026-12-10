import Foundation

/// What a change of workouts in Health sets off: a Watch workout arriving after Blocwerk wrote its own removes
/// Blocwerk's, also while the app is closed.
struct HealthBackgroundCheck: Sendable {
    let saver: HealthSaver
    /// The signed-in account's instance; nil when it cannot be reached without the climber (signed out, Face ID lock).
    let service: @Sendable () async -> (any HealthService)?
    /// When HealthKit is told the check is done even if it is not: the system gives a woken app little time.
    var deadline: Duration = .seconds(20)

    /// Runs the duplicate check, then calls `done` exactly once, in every case and at the latest at the deadline:
    /// HealthKit stops waking the app once it has waited for it three times in vain. A check cut off goes on while the
    /// app may run, and everything else is done when the app opens.
    func changed(error: (any Error)?, done: @escaping @Sendable () -> Void) async {
        let completion = HealthOnceCall(done)
        guard error == nil else {
            completion.call()
            return
        }
        await withTaskGroup(of: Void.self) { group in
            group.addTask {
                if let service = await service() {
                    try? await saver.checkDuplicates(service)
                }
            }
            group.addTask {
                try? await Task.sleep(for: deadline)
            }
            await group.next()
            completion.call()
            group.cancelAll()
        }
    }
}
