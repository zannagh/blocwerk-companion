import Foundation
import Observation

/// The way into the Walls tab: Home and the session page ask for a wall, "Start session" for the gyms.
@MainActor
@Observable
final class WallNavigator {
    var request: WallRequest?
    /// The list is to show the gyms.
    var wantsGyms = false

    func open(_ wallId: UUID, page: WallPage? = nil, boulderId: UUID? = nil) {
        request = WallRequest(wallId: wallId, page: page, boulderId: boulderId)
    }
}
