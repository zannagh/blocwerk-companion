import SwiftUI

/// A page of the wall carousel that is still on the web: its title, a line on what is there, and the web page.
struct WallWebPage: View {
    let wallId: UUID
    let page: WallPage
    var memberCount: Int?

    var body: some View {
        BWPage {
            BWPageTitle(page.title)
            if page == .members, let memberCount {
                BWStatTile(value: "\(memberCount)", label: "Members")
            }
            WebPageCard(path: path, message: message)
            if page == .activity {
                WallAdminLinks(wallId: wallId)
            }
        }
    }

    private var path: String {
        let wall = WallRoute.wall(wallId).webPath
        return page.webView.map { "\(wall)?view=\($0)" } ?? wall
    }

    private var message: String {
        switch page {
        case .activity: "The wall's activity is on the web for now."
        case .members: "The member list and the leaderboard are on the web for now."
        case .details: "The wall's temperature and gallery are on the web for now."
        case .overview, .boulders: "This page is on the web for now."
        }
    }
}
