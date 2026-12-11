import Foundation
import HealthKit

/// Writes climbing workouts, their effort rating and estimated energy with HealthKit. Every query behind a deletion asks
/// for this app's own objects only.
struct HealthKitWorkoutStore: HealthWorkoutStore {
    private static let effortType = HKQuantityType(.workoutEffortScore)
    private static let energyType = HKQuantityType(.activeEnergyBurned)
    /// Marks energy that Blocwerk estimated rather than measured.
    private static let estimateKey = "BlocwerkEstimate"
    /// The writing device's `HealthDeviceMark`.
    private static let deviceKey = "BlocwerkDevice"

    private let store = HKHealthStore()

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }
    var maySave: Bool { store.authorizationStatus(for: .workoutType()) == .sharingAuthorized }
    var maySaveEffort: Bool { store.authorizationStatus(for: Self.effortType) == .sharingAuthorized }
    var maySaveEnergy: Bool { store.authorizationStatus(for: Self.energyType) == .sharingAuthorized }

    func requestSaveAccess() async throws {
        let shared: Set<HKSampleType> = [.workoutType(), Self.effortType, Self.energyType]
        let read: Set<HKObjectType> = [.workoutType(), Self.effortType, HKQuantityType(.bodyMass)]
        try await store.requestAuthorization(toShare: shared, read: read)
    }

    func bodyMass() async throws -> Double? {
        let query = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: HKQuantityType(.bodyMass))],
            sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)], limit: 1)
        do {
            return try await query.result(for: store).first?.quantity.doubleValue(for: .gramUnit(with: .kilo))
        } catch let error as HKError
            where [.errorNoData, .errorAuthorizationDenied, .errorAuthorizationNotDetermined].contains(error.code) {
            return nil
        }
    }

    func showsOtherWorkouts() async throws -> Bool {
        // More than one, as the newest may be another Blocwerk build's, which does not count.
        try await !others(nil, limit: 50).isEmpty
    }

    func otherWorkouts(in interval: DateInterval) async throws -> [HealthOtherWorkout] {
        let during = HKQuery.predicateForSamples(withStart: interval.start, end: interval.end, options: [])
        return try await others(during, limit: nil).map { workout in
            HealthOtherWorkout(
                start: workout.startDate, end: workout.endDate, isClimbing: workout.workoutActivityType == .climbing)
        }
    }

    func ownWorkouts(in interval: DateInterval?) async throws -> [HealthOwnWorkout] {
        let during = interval.map { HKQuery.predicateForSamples(withStart: $0.start, end: $0.end, options: []) }
        // Every rating of the time, once: the ones no workout here is related to are left by an earlier version.
        let ratings = try await ownEfforts(during)
        var found: [HealthOwnWorkout] = []
        for workout in try await ownWorkoutObjects(during) {
            if let sync = Self.syncText(workout).flatMap(HealthSyncID.init) {
                found.append(try await ownWorkout(workout, sync, among: ratings))
            }
        }
        return found
    }

    func save(_ draft: HealthWorkoutDraft) async throws {
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .climbing
        let builder = HKWorkoutBuilder(healthStore: store, configuration: configuration, device: nil)
        do {
            try await builder.beginCollection(at: draft.start)
            var metadata: [String: Any] = [
                HKMetadataKeySyncIdentifier: draft.sync.text, HKMetadataKeySyncVersion: draft.version,
                HKMetadataKeyIndoorWorkout: true, HKMetadataKeyTimeZone: draft.timeZone,
            ]
            metadata[Self.deviceKey] = draft.device
            try await builder.addMetadata(metadata)
            if let energy = draft.energy {
                try await Self.add(Self.energySample(energy, of: draft), to: builder)
            }
            try await builder.endCollection(at: draft.end)
        } catch {
            builder.discardWorkout()
            throw error
        }
        _ = try await builder.finishWorkout()
    }

    func setEffort(_ effort: Int?, of workout: HealthOwnWorkout) async throws {
        let marked = Self.marked(Self.effortText(workout.sync))
        if let effort {
            let earlier = try await ownEfforts(marked).map(Self.version).max() ?? 0
            try await relate(effort, to: workout, version: max(workout.version, earlier + 1))
        }
        // Read again, oldest first: the new one may have replaced the earlier ones already.
        let ratings = try await ownEfforts(marked)
        try await delete(effort == nil ? ratings : ratings.dropLast())
    }

    func delete(_ workout: HealthOwnWorkout) async throws {
        try await delete(try await ownWorkoutObjects(HKQuery.predicateForObject(with: workout.id)))
        try await deleteEnergy(of: workout.sync, version: workout.version)
    }

    func deleteStrayEfforts(of workout: HealthOwnWorkout) async throws {
        guard let object = try await ownWorkoutObjects(HKQuery.predicateForObject(with: workout.id)).first else {
            return
        }
        let related = try await ownEfforts(HKQuery.predicateForWorkoutEffortSamplesRelated(workout: object, activity: nil))
        let kept = Set(related.map(\.uuid))
        let marked = try await ownEfforts(Self.marked(Self.effortText(workout.sync)))
        try await delete(marked.filter { !kept.contains($0.uuid) })
    }

    func deleteAll(_ sync: HealthSyncID) async throws {
        let ratings = try await ownEfforts(Self.marked(Self.effortText(sync)))
        try await delete(try await ownWorkoutObjects(Self.marked(sync.text)))
        try await delete(ratings)
        try await deleteEnergy(of: sync, version: nil)
    }

    /// Deleted without reading it, which is not asked for; only while it may be written, as HealthKit refuses
    /// otherwise.
    func deleteEnergy(of sync: HealthSyncID, version: Int?) async throws {
        guard maySaveEnergy else {
            return
        }
        var marks = [Self.marked(Self.energyText(sync))]
        if let version {
            marks.append(HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeySyncVersion, allowedValues: [version]))
        }
        let predicate = own(NSCompoundPredicate(andPredicateWithSubpredicates: marks))
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
            store.deleteObjects(of: Self.energyType, predicate: predicate) { _, _, error in
                if let error, (error as? HKError)?.code != .errorNoData {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }
    }
}

private extension HealthKitWorkoutStore {
    static func syncText(_ object: HKObject) -> String? {
        object.metadata?[HKMetadataKeySyncIdentifier] as? String
    }

    static func effortText(_ sync: HealthSyncID) -> String {
        "\(sync.text):effort"
    }

    static func energyText(_ sync: HealthSyncID) -> String {
        "\(sync.text):energy"
    }

    static func add(_ sample: HKSample, to builder: HKWorkoutBuilder) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
            builder.add([sample]) { added, error in
                if added {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: error ?? HKError(.errorNoData))
                }
            }
        }
    }

    /// Over the whole workout, with its version, so that an edit's new version replaces it.
    static func energySample(_ kilocalories: Double, of draft: HealthWorkoutDraft) -> HKQuantitySample {
        HKQuantitySample(
            type: energyType, quantity: HKQuantity(unit: .kilocalorie(), doubleValue: kilocalories),
            start: draft.start, end: draft.end,
            metadata: [
                HKMetadataKeySyncIdentifier: energyText(draft.sync), HKMetadataKeySyncVersion: draft.version,
                estimateKey: true,
            ])
    }

    static func version(_ object: HKObject) -> Int {
        (object.metadata?[HKMetadataKeySyncVersion] as? NSNumber)?.intValue ?? 0
    }

    static func marked(_ text: String) -> NSPredicate {
        HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeySyncIdentifier, allowedValues: [text])
    }

    func own(_ predicate: NSPredicate?) -> NSPredicate {
        let mine = HKQuery.predicateForObjects(from: HKSource.default())
        return NSCompoundPredicate(andPredicateWithSubpredicates: [mine, predicate].compactMap(\.self))
    }

    /// Only a rating related to the workout counts: one the climber deleted, or never related, is none.
    func ownWorkout(
        _ workout: HKWorkout, _ sync: HealthSyncID, among ratings: [HKQuantitySample]
    ) async throws -> HealthOwnWorkout {
        let related = HKQuery.predicateForWorkoutEffortSamplesRelated(workout: workout, activity: nil)
        let mine = try await ownEfforts(related)
        let kept = Set(mine.map(\.uuid))
        let text = Self.effortText(sync)
        return HealthOwnWorkout(
            id: workout.uuid, sync: sync, version: Self.version(workout), start: workout.startDate, end: workout.endDate,
            device: workout.metadata?[Self.deviceKey] as? String,
            effort: mine.last.map { Int($0.quantity.doubleValue(for: .appleEffortScore()).rounded()) },
            hasStrayEfforts: ratings.contains { Self.syncText($0) == text && !kept.contains($0.uuid) })
    }

    func ownWorkoutObjects(_ predicate: NSPredicate?) async throws -> [HKWorkout] {
        let query = HKSampleQueryDescriptor(predicates: [.workout(own(predicate))], sortDescriptors: [SortDescriptor(\.startDate)])
        return try await query.result(for: store).filter { HealthSyncID.isMarked(Self.syncText($0)) }
    }

    /// Oldest version first.
    func ownEfforts(_ predicate: NSPredicate?) async throws -> [HKQuantitySample] {
        let query = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: Self.effortType, predicate: own(predicate))],
            sortDescriptors: [SortDescriptor(\.startDate)])
        return try await query.result(for: store)
            .filter { HealthSyncID.isMarked(Self.syncText($0)) }
            .sorted { Self.version($0) < Self.version($1) }
    }

    func others(_ predicate: NSPredicate?, limit: Int?) async throws -> [HKWorkout] {
        let notMine = NSCompoundPredicate(notPredicateWithSubpredicate: HKQuery.predicateForObjects(from: HKSource.default()))
        let all = NSCompoundPredicate(andPredicateWithSubpredicates: [notMine, predicate].compactMap(\.self))
        let query = HKSampleQueryDescriptor(
            predicates: [.workout(all)], sortDescriptors: [SortDescriptor(\.startDate, order: .reverse)], limit: limit)
        return try await query.result(for: store).filter { !HealthSyncID.isMarked(Self.syncText($0)) }
    }

    func relate(_ effort: Int, to workout: HealthOwnWorkout, version: Int) async throws {
        guard let object = try await ownWorkoutObjects(HKQuery.predicateForObject(with: workout.id)).first else {
            throw HKError(.errorNoData)
        }
        let sample = HKQuantitySample(
            type: Self.effortType, quantity: HKQuantity(unit: .appleEffortScore(), doubleValue: Double(effort)),
            start: workout.start, end: workout.end,
            metadata: [HKMetadataKeySyncIdentifier: Self.effortText(workout.sync), HKMetadataKeySyncVersion: version])
        try await store.save(sample)
        do {
            guard try await store.relateWorkoutEffortSample(sample, with: object, activity: nil) else {
                throw HKError(.errorNoData)
            }
        } catch {
            try? await store.delete(sample)
            throw error
        }
    }

    func delete(_ objects: [HKObject]) async throws {
        if !objects.isEmpty {
            try await store.delete(objects)
        }
    }
}
