import Foundation

/// Which `PublicWallService` the wall settings use: the sample on the sample walls, else the active instance's.
enum PublicWallServices {
    @MainActor
    static func current(instances: InstanceStore) -> (any PublicWallService)? {
        if DebugLaunch.usesWallFixtures {
            return FixturePublicWallService.shared
        }
        return instances.client.map { HTTPPublicWallService(client: $0) }
    }
}
