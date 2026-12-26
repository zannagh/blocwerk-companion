import Foundation
import Observation

/// The way into the Walls tab: Home and the session page ask for a wall or a page, "Start session" for the gyms.
@MainActor
@Observable
final class WallNavigator {
    var request: WallRequest?
    /// Pages to show that are not just a wall: a gym, "Choose your home", or what a notification is about.
    var pages: [WallRoute]?
    /// What the Walls tab shows above its list, as that tab says it.
    @ObservationIgnored var shown: [WallRoute] = []
    /// Counts what was opened: a page asked for while it is already in front reads again.
    private(set) var openings = 0
    /// The list is to show the gyms.
    var wantsGyms = false
    /// A linked gym for somebody who is signed out.
    var publicGym: PublicGymVisit?

    func opened() {
        openings += 1
    }

    func open(_ wallId: UUID, page: WallPage? = nil, boulderId: UUID? = nil) {
        request = WallRequest(wallId: wallId, page: page, boulderId: boulderId)
    }
}
