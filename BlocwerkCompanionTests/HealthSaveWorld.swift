import Foundation
@testable import Blocwerk

/// A phone with an old Watch workout, which proves that reading works.
final class HealthSaveWorld: Sendable {
    let store = FakeHealthWorkoutStore()
    let service = FakeHealthService()
    let memory: HealthSaveMemory
    let saver: HealthSaver

    init() {
        let directory = FileManager.default.temporaryDirectory.appending(path: "save-\(UUID().uuidString)", directoryHint: .isDirectory)
        memory = HealthSaveMemory(directory: directory)
        saver = HealthSaver(store: store, memory: memory, now: { HealthTestData.now })
        store.others = [DateInterval(start: HealthTestData.ago(50_000), end: HealthTestData.ago(49_900))]
    }

    /// Since yesterday.
    func switchOn() throws {
        try memory.update(service.partition) {
            $0.isOn = true
            $0.since = HealthTestData.ago(1_440)
        }
    }

    /// The only activity; returned for later edits.
    @discardableResult
    func climb(_ activity: HealthSyncActivity = HealthSaveWorld.session()) -> HealthSyncActivity {
        service.list = [activity]
        return activity
    }

    func watch(from: Double, to: Double) {
        store.others.append(DateInterval(start: HealthTestData.ago(from), end: HealthTestData.ago(to)))
    }

    func status(of id: UUID) throws -> HealthSaveRecordStatus? {
        try memory.read(service.partition).records[id]?.status
    }

    static func session(
        _ id: UUID = UUID(), revision: Int = 1, from: Double = 100, to: Double = 40, source: String = "LiveSession",
        gym: Bool = false, typed: Int? = nil, effort: Int? = nil, effortSource: String? = "User",
        boulders: Int? = 3, hangboard: Int? = 0, pullups: Int? = 0
    ) -> HealthSyncActivity {
        let start = HealthTestData.ago(from)
        let end = HealthTestData.ago(to)
        return HealthSyncActivity(
            id: id, revision: revision, startedAt: start, lastEventAt: end, start: start, end: end, timeSource: source,
            durationIsManual: typed != nil, gymImport: gym, effort: effort, effortSource: effort == nil ? nil : effortSource,
            durationMinutes: typed ?? Int(from - to), boulderCount: boulders, hangboardCount: hangboard, pullupCount: pullups)
    }
}
