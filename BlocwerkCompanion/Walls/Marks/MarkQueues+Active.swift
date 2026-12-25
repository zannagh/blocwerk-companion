import Foundation

extension MarkQueues {
    /// The source whose queue the pages outside the Walls tab write to: the signed-in instance's.
    static func activeSource(instances: InstanceStore, auth: AuthStore) -> (any WallDataSource)? {
        if DebugLaunch.tabSamples != nil || DebugLaunch.usesActivityFixtures {
            return FixtureWallDataSource()
        }
        guard auth.state.isSignedIn, let client = instances.client else {
            return nil
        }
        return HTTPWallDataSource(client: client)
    }
}
