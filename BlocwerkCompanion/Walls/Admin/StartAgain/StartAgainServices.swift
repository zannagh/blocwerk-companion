import Foundation

/// Which `StartAgainService` the wall settings use: the sample on the sample walls, else the active instance's.
enum StartAgainServices {
    @MainActor
    static func current(instances: InstanceStore) -> (any StartAgainService)? {
        if DebugLaunch.usesWallFixtures {
            return FixtureStartAgainService.shared
        }
        return instances.client.map { HTTPStartAgainService(client: $0) }
    }
}
