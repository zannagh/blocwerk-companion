import SwiftUI

/// The page of a route on the Walls tab.
struct WallRouteScreen: View {
    let route: WallRoute

    var body: some View {
        // The wall and boulder pages are on the web until their native views land.
        BWPage {
            BWBackTitle(title: "Wall")
            WebPageCard(path: route.webPath)
        }
        .bwTopBar()
    }
}
