import Foundation
import Observation

/// The boulder last looked at on each wall and in each gym, for Browse during a session. Only in memory: nothing of it is
/// kept on disk or sent.
@MainActor
@Observable
final class LastBoulders {
    @ObservationIgnored private var routes: [SessionPlace: WallRoute] = [:]
    /// The one Browse just opened, until its page says whether it is still there.
    @ObservationIgnored private var opened: WallRoute?
    /// Browse opened it, but it is gone or archived: the Walls tab goes back to the browser under it.
    private(set) var missed: WallRoute?

    func route(in place: SessionPlace) -> WallRoute? {
        routes[place]
    }

    /// Browse opens this boulder.
    func opens(_ route: WallRoute) {
        opened = route
    }

    /// A boulder's page shows whether it is there; one that is gone or archived is not led back to.
    func looked(at route: WallRoute, isThere: Bool) {
        guard let place = route.boulderPlace else {
            return
        }
        if isThere {
            routes[place] = route
        } else if routes[place]?.boulderId == route.boulderId {
            routes[place] = nil
        }
        if opened?.boulderId == route.boulderId {
            opened = nil
            missed = isThere ? nil : route
        }
    }

    func leftMissed() {
        missed = nil
    }

    func forget() {
        (routes, opened, missed) = ([:], nil, nil)
    }
}
