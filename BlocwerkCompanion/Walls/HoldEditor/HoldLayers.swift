import Foundation

/// What the reader has switched on to be shown on the photo.
struct HoldLayers: Equatable, Sendable {
    var outlines = true
    var names = false
    /// A notch on each hold with a pull direction, and the picked one's arrow.
    var pulls = false
    /// How often each area is used, on the photo under the holds.
    var heat = false
    /// Holds the last update did not find.
    var notFound = false
    /// The photo turns into the scan's sharper picture when zoomed in, on a scanned wall.
    var sharp = true
}

/// The names, pull directions and the sharp picture are kept for the next visit; the other layers start as they always do.
extension HoldLayers {
    private static let namesKey = "bwHoldNames"
    private static let pullsKey = "bwPullDirections"
    /// Kept as "off", so that it is on where nothing was said.
    private static let plainKey = "bwPlainPhoto"

    /// Where they are kept. A run on the fixtures starts with an empty place, so it does not depend on an earlier one.
    @MainActor static let store: UserDefaults = {
        let own = "bwFixtureLayers"
        guard DebugLaunch.usesWallFixtures, let defaults = UserDefaults(suiteName: own) else {
            return .standard
        }
        defaults.removePersistentDomain(forName: own)
        return defaults
    }()

    init(kept store: UserDefaults) {
        self.init()
        names = store.bool(forKey: Self.namesKey)
        pulls = store.bool(forKey: Self.pullsKey)
        sharp = !store.bool(forKey: Self.plainKey)
    }

    func keep(in store: UserDefaults) {
        store.set(names, forKey: Self.namesKey)
        store.set(pulls, forKey: Self.pullsKey)
        store.set(!sharp, forKey: Self.plainKey)
    }
}
