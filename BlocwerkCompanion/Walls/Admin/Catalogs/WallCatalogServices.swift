import Foundation

/// Which `WallCatalogService` the wall settings use: the sample on the sample walls, else the active instance's.
enum WallCatalogServices {
    @MainActor
    static func current(instances: InstanceStore) -> (any WallCatalogService)? {
        if DebugLaunch.usesWallFixtures {
            return FixtureWallCatalogService.shared
        }
        return instances.client.map { HTTPWallCatalogService(client: $0) }
    }
}
