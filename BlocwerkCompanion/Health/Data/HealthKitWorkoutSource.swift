import Foundation
import HealthKit

/// Climbing workouts and their effort rating from HealthKit, without those Blocwerk wrote. Read only.
struct HealthKitWorkoutSource: HealthWorkoutSource {
    private let store = HKHealthStore()

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    func requestAccess() async throws {
        let read: Set<HKObjectType> = [HKObjectType.workoutType(), HKQuantityType(.workoutEffortScore)]
        try await store.requestAuthorization(toShare: [], read: read)
    }

    func climbingWorkouts(in interval: DateInterval) async throws -> [HealthWorkout] {
        let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
            HKQuery.predicateForWorkouts(with: .climbing),
            HKQuery.predicateForSamples(withStart: interval.start, end: interval.end, options: []),
        ])
        let query = HKSampleQueryDescriptor(predicates: [.workout(predicate)], sortDescriptors: [SortDescriptor(\.startDate)])
        var found: [HealthWorkout] = []
        for workout in try await query.result(for: store)
        where workout.sourceRevision.source.bundleIdentifier != Bundle.main.bundleIdentifier
            && !HealthSyncID.isMarked(workout.metadata?[HKMetadataKeySyncIdentifier] as? String) {
            var read = HealthWorkout(id: workout.uuid, start: workout.startDate, end: workout.endDate)
            do {
                read.effort = try await effort(of: workout)
            } catch {
                read.effortUnreadable = true
            }
            found.append(read)
        }
        return found
    }

    /// The newest rating the climber gave; Apple's estimate is not read. nil when there is none.
    private func effort(of workout: HKWorkout) async throws -> Int? {
        let related = HKQuery.predicateForWorkoutEffortSamplesRelated(workout: workout, activity: nil)
        let query = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: HKQuantityType(.workoutEffortScore), predicate: related)],
            sortDescriptors: [SortDescriptor(\.startDate, order: .reverse)], limit: 1)
        guard let sample = try await query.result(for: store).first else {
            return nil
        }
        let value = Int(sample.quantity.doubleValue(for: .appleEffortScore()).rounded())
        return EffortScale.range.contains(value) ? value : nil
    }
}
