import Foundation

/// Which `PublicWallNoticeService` the Walls tab uses: the sample for debug screenshots, else the active instance's.
enum PublicWallNoticeServices {
    @MainActor
    static func current(instances: InstanceStore) -> (any PublicWallNoticeService)? {
        if DebugLaunch.usesProfileFixtures {
            return FixturePublicWallNoticeService()
        }
        return instances.client.map { APIPublicWallNoticeService(client: $0) }
    }
}
