import Foundation

/// Which `EarlierPhotoService` the wall settings use: the sample on the sample walls, else the active instance's.
enum EarlierPhotoServices {
    @MainActor
    static func current(instances: InstanceStore) -> (any EarlierPhotoService)? {
        if DebugLaunch.usesWallFixtures {
            return FixtureEarlierPhotoService.shared
        }
        return instances.client.map { HTTPEarlierPhotoService(client: $0) }
    }
}
