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

    /// Whether a boulder's form asks for its place on the map; the samples do with a map.
    static func takesPlaces(_ served: ServedContract?) -> Bool {
        served?.takesPlacesInSections == true || FixtureGymService.showsMap
    }

    /// Where a gym's map keeps the filter on this iPhone: never the reader's own in screenshots.
    static var defaults: UserDefaults {
        DebugLaunch.tabSamples?.contains("gyms") == true ? FixtureGymKept.defaults : .standard
    }
}
