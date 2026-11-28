import Foundation

/// Which `ProfileService` the screens use: the sample for debug screenshots, else the active instance's.
enum ProfileServices {
    @MainActor
    static func current(instances: InstanceStore) -> (any ProfileService)? {
        if DebugLaunch.usesProfileFixtures {
            return FixtureProfileService()
        }
        return instances.client.map { APIProfileService(client: $0) }
    }
}
