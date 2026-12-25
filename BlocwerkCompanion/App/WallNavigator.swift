import Foundation
import Observation

/// The way into the Walls tab: Home and the session page ask for a wall or a page, "Start session" for the gyms.
@MainActor
@Observable
final class WallNavigator {
    var request: WallRequest?
    /// Pages to show that are not just a wall: a gym, "Choose your home wall", or what a notification is about.
    var pages: [WallRoute]?
    /// The list is to show the gyms.
    var wantsGyms = false

    func open(_ wallId: UUID, page: WallPage? = nil, boulderId: UUID? = nil) {
        request = WallRequest(wallId: wallId, page: page, boulderId: boulderId)
    }
}
