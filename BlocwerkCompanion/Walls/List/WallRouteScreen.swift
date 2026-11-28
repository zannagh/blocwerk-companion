import SwiftUI

/// The page of a route on the Walls tab.
struct WallRouteScreen: View {
    let route: WallRoute

    var body: some View {
        switch route {
        case .wall(let wallId):
            WallView(wallId: wallId)
        case .boulder(let wallId, let boulderId):
            BoulderView(wallId: wallId, boulderId: boulderId)
        case .member(let userId):
            MemberProfileView(userId: userId)
        }
    }
}
