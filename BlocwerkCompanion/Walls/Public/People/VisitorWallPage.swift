import SwiftUI

/// The wall carousel's Activity or Members page for a visitor of a public wall, as the website's guest page shows it.
/// Without an answer it stays the page that says what members see.
struct VisitorWallPage<Fallback: View>: View {
    let page: WallPage
    let source: PublicWallDataSource
    let model: VisitorWallModel
    @ViewBuilder let fallback: Fallback

    var body: some View {
        Group {
            switch model.state {
            case .loading:
                BWPage {
                    BWPageTitle(page.title)
                    BWLoadingText()
                }
            case .unavailable:
                fallback
            case .shown(let wall):
                BWPage {
                    BWPageTitle(page.title)
                    if page == .members {
                        VisitorMembersCard(members: wall.members)
                        VisitorLeaderboardCard(rows: wall.leaderboard)
                    } else {
                        VisitorActivityCard(rows: wall.activity, onWall: true)
                    }
                }
                .refreshable { await model.read(from: source.makeVisitor()) }
            }
        }
        .task { await model.load(from: source.makeVisitor()) }
    }
}
