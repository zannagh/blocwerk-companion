import SwiftUI

/// The page of a route on the Walls tab.
struct WallRouteScreen: View {
    let route: WallRoute

    var body: some View {
        switch route {
        case .wall(let wallId):
            WallView(wallId: wallId)
        case .boulder:
            // The boulder page is on the web until its native view lands.
            BWPage {
                BWBackTitle(title: "Boulder")
                WebPageCard(path: route.webPath)
            }
            .bwTopBar()
        }
    }
}
