import Foundation
@testable import Blocwerk

/// A phone with an old Watch workout, which proves that reading works.
final class HealthSaveWorld: Sendable {
    let store: FakeHealthWorkoutStore
    let service: FakeHealthService
    let memory: HealthSaveMemory
    let saver: HealthSaver
    /// This device's mark on what it writes.
    let device: String

    /// `phone` shares its Health and instance: a second iPhone or iPad on the same account, or, with `reinstalled`, the
    /// same iPhone after the app was deleted and installed again (its memory gone, its device mark kept). `weight` is the
    /// one entered in the app.
    init(besides phone: HealthSaveWorld? = nil, reinstalled: Bool = false, weight: Double? = nil) {
        let directory = FileManager.default.temporaryDirectory.appending(path: "save-\(UUID().uuidString)", directoryHint: .isDirectory)
        store = phone?.store ?? FakeHealthWorkoutStore()
        service = phone?.service ?? FakeHealthService()
        memory = HealthSaveMemory(directory: directory)
        let device = reinstalled ? (phone?.device ?? UUID().uuidString) : UUID().uuidString
        self.device = device
        saver = HealthSaver(store: store, memory: memory, now: { HealthTestData.now }, device: { device }, weight: { weight })
        if phone == nil {
            store.others = [HealthOtherWorkout(start: HealthTestData.ago(50_000), end: HealthTestData.ago(49_900), isClimbing: true)]
        }
    }

    /// Since yesterday.
    func switchOn() throws {
        try memory.update(service.partition) {
            $0.isOn = true
            $0.since = HealthTestData.ago(1_440)
        }
    }

    /// The only activity, ended on this phone; returned for later edits.
    @discardableResult
    func climb(_ activity: HealthSyncActivity = HealthSaveWorld.session()) -> HealthSyncActivity {
        climbs([activity])
        return activity
    }

    /// The activities, all ended on this phone.
    func climbs(_ activities: [HealthSyncActivity]) {
        service.list = activities
        activities.forEach(ended)
    }

    /// Notes that this phone ended `activity`'s session.
    func ended(_ activity: HealthSyncActivity) {
        let session = HealthEndedSession(start: activity.startedAt, end: activity.lastEventAt, activity: activity.id)
        try? saver.noteEnded(session, service)
    }

    func sync(_ activity: UUID) -> HealthSyncID {
        HealthSyncID(instance: service.instanceKey, activity: activity)
    }

    /// Another source's workout, minutes ago: a climbing one unless `climbing` says otherwise.
    func watch(from: Double, to: Double, climbing: Bool = true) {
        store.others.append(HealthOtherWorkout(start: HealthTestData.ago(from), end: HealthTestData.ago(to), isClimbing: climbing))
    }

    func status(of id: UUID) throws -> HealthSaveRecordStatus? {
        try memory.read(service.partition).records[id]?.status
    }

    static func session(
        _ id: UUID = UUID(), revision: Int = 1, from: Double = 100, to: Double = 40, firstItem: Double? = nil, source: String = "LiveSession",
        gym: Bool = false, typed: Int? = nil, effort: Int? = nil, effortSource: String? = "User",
        boulders: Int? = 3, hangboard: Int? = 0, pullups: Int? = 0
    ) -> HealthSyncActivity {
        let start = HealthTestData.ago(from)
        let end = HealthTestData.ago(to)
        return HealthSyncActivity(
            id: id, revision: revision, startedAt: firstItem.map(HealthTestData.ago) ?? start, lastEventAt: end, start: start, end: end, timeSource: source,
            durationIsManual: typed != nil, gymImport: gym, effort: effort, effortSource: effort == nil ? nil : effortSource,
            durationMinutes: typed ?? Int(from - to), boulderCount: boulders, hangboardCount: hangboard, pullupCount: pullups)
    }
}
