import Foundation

/// Where the live session is read and changed: the active instance, or sample data in debug screenshots.
@MainActor
enum SessionServices {
    static func service(for instances: InstanceStore) -> (any ActivityService)? {
        if DebugLaunch.tabSamples != nil {
            return FixtureActivityService(hasActiveSession: true)
        }
        return instances.client.map(APIActivityService.init(client:))
    }
}
