import Foundation
@testable import Blocwerk

/// One device against a fake instance and a fake HealthKit; `reinstalled()` is the same with nothing remembered.
struct HealthWorld {
    let source = FakeHealthWorkoutSource()
    let service = FakeHealthService()
    let memory = HealthWorld.newMemory()
    let sync: HealthSync

    init() {
        sync = HealthSync(source: source, memory: memory, now: { HealthTestData.now })
    }

    func reinstalled() -> HealthSync {
        HealthSync(source: source, memory: HealthWorld.newMemory(), now: { HealthTestData.now })
    }

    private static func newMemory() -> HealthMemory {
        HealthMemory(directory: FileManager.default.temporaryDirectory.appending(
            path: "health-\(UUID().uuidString)", directoryHint: .isDirectory))
    }
}
