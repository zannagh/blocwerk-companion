import Foundation
import Observation

/// What "Start session" offers: the reader's walls and the gyms they climb in, read at the same time.
@MainActor
@Observable
final class StartSessionModel {
    /// The others are behind "All gyms", as on the web.
    static let gymsShown = 5

    private(set) var walls: [MeWall]?
    private(set) var wallsError: String?
    private(set) var gyms: [Gym] = []
    /// Whether the instance has gyms; nil while that is read.
    private(set) var offersGyms: Bool?

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load(from activity: ActivityViewModel, gyms service: (any GymService)?) async {
        async let gymsRead: Void = loadGyms(from: service)
        await loadWalls(from: activity)
        await gymsRead
    }

    func loadWalls(from activity: ActivityViewModel) async {
        wallsError = nil
        do {
            walls = try await activity.loadWalls()
        } catch {
            wallsError = ActivityError.message(for: error, doing: "load your walls")
        }
    }

    /// A failure says nothing: the walls can be picked without the gyms.
    private func loadGyms(from service: (any GymService)?) async {
        guard let service else {
            offersGyms = false
            return
        }
        if let found = try? await service.climbedIn(limit: Self.gymsShown) {
            (gyms, offersGyms) = (found, true)
        } else {
            // An older instance has gyms but not this route.
            offersGyms = GymListModel.isRemembered(service, in: defaults)
        }
    }
}
