import Foundation

/// Where the gyms are read: the active instance, or sample data in debug screenshots.
@MainActor
enum GymServices {
    static func service(for instances: InstanceStore) -> (any GymService)? {
        if DebugLaunch.tabSamples?.contains("gyms") == true {
            return FixtureGymService()
        }
        return instances.client.map(APIGymService.init(client:))
    }
}
