import Foundation

/// Which `WallStandingService` the wall page uses: the sample on the sample walls, else the active instance's.
enum WallStandingServices {
    @MainActor
    static func current(
        instances: InstanceStore, source: (any WallDataSource)?, isSignedIn: Bool
    ) -> (any WallStandingService)? {
        if DebugLaunch.usesWallFixtures {
            return DebugLaunch.wallStanding.map { FixtureWallStandingService(sample: $0) }
        }
        return service(source: source, isSignedIn: isSignedIn, client: instances.client)
    }

    /// Only for a signed-in reader's own walls: a public or demo wall is never asked about.
    static func service(source: (any WallDataSource)?, isSignedIn: Bool, client: APIClient?) -> (any WallStandingService)? {
        guard isSignedIn, source is HTTPWallDataSource, let client else {
            return nil
        }
        return HTTPWallStandingService(client: client)
    }
}
