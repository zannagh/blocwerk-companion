import Foundation

/// Writing workouts to Apple Health. Only ever changes what this app wrote.
protocol HealthWorkoutStore: Sendable {
    var isAvailable: Bool { get }
    /// Whether workouts may be written. Without it the app's own workouts may be unreadable too.
    var maySave: Bool { get }
    var maySaveEffort: Bool { get }
    var maySaveEnergy: Bool { get }

    /// Shows Apple's sheet for the types not asked about yet; what was answered before stays.
    func requestSaveAccess() async throws
    /// The newest body weight in Health, in kg; nil when there is none or reading it is not allowed. Throws when Health
    /// cannot be read now (the phone is locked).
    func bodyMass() async throws -> Double?
    /// Whether Health shows any workout of another source, however old: the only proof that reading is allowed.
    func showsOtherWorkouts() async throws -> Bool
    /// Other sources' workouts of every kind touching `interval`, each saying whether it is a climbing workout.
    func otherWorkouts(in interval: DateInterval) async throws -> [HealthOtherWorkout]
    /// This app's workouts touching `interval`; nil is all of them.
    func ownWorkouts(in interval: DateInterval?) async throws -> [HealthOwnWorkout]
    /// Adds a workout, with its energy when the draft has one. Whether it replaces an earlier version is not relied on.
    func save(_ draft: HealthWorkoutDraft) async throws
    /// Sets, replaces or (nil) removes this app's rating of its own workout.
    func setEffort(_ effort: Int?, of workout: HealthOwnWorkout) async throws
    /// Deletes one workout and the energy written with it. Its rating stays behind until `deleteStrayEfforts` is called for the version that is kept.
    func delete(_ workout: HealthOwnWorkout) async throws
    /// Deletes this app's ratings of `workout`'s activity that are not related to `workout` itself. Only allowed while
    /// ratings may be written.
    func deleteStrayEfforts(of workout: HealthOwnWorkout) async throws
    /// Deletes this app's energy of one version of a workout, or (nil) of all. Not possible while energy may not be
    /// written.
    func deleteEnergy(of sync: HealthSyncID, version: Int?) async throws
    /// Deletes every version of a workout, its ratings and its energy.
    func deleteAll(_ sync: HealthSyncID) async throws
}
