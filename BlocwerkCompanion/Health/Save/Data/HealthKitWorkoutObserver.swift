import HealthKit
import Synchronization

/// Tells `HealthBackgroundCheck` when workouts change in Health, also while the app is closed (background delivery).
/// Set up at every launch, as HealthKit asks: a launch it caused delivers its changes to the query set up then.
final class HealthKitWorkoutObserver: Sendable {
    static let shared = HealthKitWorkoutObserver()

    private let store = HKHealthStore()
    /// The check to run, once given; whether the query runs.
    private let state = Mutex<(check: HealthBackgroundCheck?, running: Bool)>((nil, false))

    /// Keeps `check` and starts, if Blocwerk may already write workouts.
    func start(_ check: HealthBackgroundCheck) {
        state.withLock { $0.check = check }
        startIfAllowed()
    }

    /// Starts once, and only after the climber allowed Blocwerk to write workouts (Save to Health): no one else needs
    /// waking up. Called again when Save to Health is switched on.
    func startIfAllowed() {
        guard HKHealthStore.isHealthDataAvailable(), store.authorizationStatus(for: .workoutType()) == .sharingAuthorized,
              let check = state.withLock({ Self.claim(&$0) })
        else {
            return
        }
        let query = HKObserverQuery(sampleType: .workoutType(), predicate: nil) { _, completion, error in
            let done = SystemCompletion(completion)
            Task { await check.changed(error: error) { done.call() } }
        }
        store.execute(query)
        // Immediate rather than hourly: a duplicate shows in Health from the moment the Watch has synced, and workouts
        // change seldom, so the extra wake-ups are few. HealthKit may still hold them back.
        store.enableBackgroundDelivery(for: .workoutType(), frequency: .immediate) { _, _ in }
    }

    /// The check, the first time it is asked for while there is one.
    private static func claim(_ state: inout (check: HealthBackgroundCheck?, running: Bool)) -> HealthBackgroundCheck? {
        guard !state.running, let check = state.check else {
            return nil
        }
        state.running = true
        return check
    }
}
