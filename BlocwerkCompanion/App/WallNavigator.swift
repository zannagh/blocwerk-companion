import Foundation
import Observation

/// The bottom bar's way into the Walls tab: Home and the session page ask for a wall, the Walls tab opens it.
@MainActor
@Observable
final class WallNavigator {
    var request: WallRequest?

    func open(_ wallId: UUID, page: WallPage? = nil, boulderId: UUID? = nil) {
        request = WallRequest(wallId: wallId, page: page, boulderId: boulderId)
    }
}
