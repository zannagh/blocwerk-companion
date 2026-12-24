import Foundation

/// Which `JoinRequestService` the screens use: the sample on the sample walls, else the active instance's.
enum JoinRequestServices {
    @MainActor
    static func current(instances: InstanceStore) -> (any JoinRequestService)? {
        if DebugLaunch.usesWallFixtures {
            return FixtureJoinRequestService.shared
        }
        return instances.client.map { HTTPJoinRequestService(client: $0) }
    }
}
