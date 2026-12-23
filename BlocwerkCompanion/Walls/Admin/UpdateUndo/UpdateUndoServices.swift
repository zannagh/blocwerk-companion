import Foundation

/// Which `UpdateUndoService` the wall settings use: the sample on the sample walls, else the active instance's.
enum UpdateUndoServices {
    @MainActor
    static func current(instances: InstanceStore) -> (any UpdateUndoService)? {
        if DebugLaunch.usesWallFixtures {
            return FixtureUpdateUndoService.shared
        }
        return instances.client.map { HTTPUpdateUndoService(client: $0) }
    }
}
