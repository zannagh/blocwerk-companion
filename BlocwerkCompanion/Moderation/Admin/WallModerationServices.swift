import Foundation

/// Which `WallModerationService` the screens use: the active instance's; none on the sample walls.
enum WallModerationServices {
    @MainActor
    static func current(instances: InstanceStore) -> (any WallModerationService)? {
        if DebugLaunch.usesWallFixtures {
            return nil
        }
        return instances.client.map { HTTPWallModerationService(client: $0) }
    }
}
