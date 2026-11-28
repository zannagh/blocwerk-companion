import Foundation

/// Which `WallMembersService` the screens use: the sample for debug screenshots, else the active instance's.
enum WallMembersServices {
    @MainActor
    static func current(instances: InstanceStore) -> (any WallMembersService)? {
        if DebugLaunch.usesProfileFixtures {
            return FixtureWallMembersService()
        }
        return instances.client.map { APIWallMembersService(client: $0) }
    }
}
