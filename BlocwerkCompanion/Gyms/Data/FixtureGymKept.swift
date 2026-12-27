import Foundation

/// What the sample gyms keep for the reader while the app runs: stars and map filters. Under `-bwTabSamples gyms,stars` the
/// second gym starts starred; `keptfilter` or `stalefilter` leave a filter on the first gym's map.
final class FixtureGymKept: @unchecked Sendable {
    static let shared = FixtureGymKept()
    /// Where the map's own memory goes in screenshots: never the reader's.
    nonisolated(unsafe) static let defaults = UserDefaults(suiteName: "gym-fixtures-\(UUID().uuidString)") ?? .standard

    private let lock = NSLock()
    private var favourites: Set<UUID>
    private var filters: [UUID: GymFilterMemory]

    private init() {
        let samples = DebugLaunch.tabSamples ?? []
        favourites = samples.contains("stars") ? [FixtureGymService.secondGymId] : []
        filters = [:]
        if samples.contains("keptfilter") {
            filters[FixtureGymService.gymId] = GymFilterMemory(colors: ["red"])
        } else if samples.contains("stalefilter") {
            filters[FixtureGymService.gymId] = GymFilterMemory(colors: ["red", "pink"], to: "8A")
        }
    }

    /// An instance that has none of it.
    var isOlder: Bool { DebugLaunch.tabSamples?.contains("oldserver") == true }

    func isStarred(_ id: UUID) -> Bool {
        lock.withLock { favourites.contains(id) }
    }

    func star(_ id: UUID, _ favourite: Bool) {
        lock.withLock {
            if favourite {
                favourites.insert(id)
            } else {
                favourites.remove(id)
            }
        }
    }

    func filter(of id: UUID) -> GymFilterMemory? {
        lock.withLock { filters[id] }
    }

    func keep(_ memory: GymFilterMemory?, of id: UUID) {
        lock.withLock { filters[id] = memory }
    }
}
