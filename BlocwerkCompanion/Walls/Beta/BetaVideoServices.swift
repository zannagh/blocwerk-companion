import Foundation

/// Which `BetaVideoService` the screens use: the sample with the captured fixtures, else the active instance's.
enum BetaVideoServices {
    @MainActor
    static func current(instances: InstanceStore) -> (any BetaVideoService)? {
        if DebugLaunch.usesWallFixtures {
            return FixtureBetaVideoService()
        }
        return instances.client.map { APIBetaVideoService(client: $0) }
    }
}
