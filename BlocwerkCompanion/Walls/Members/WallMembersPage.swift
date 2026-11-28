import SwiftUI

/// The wall carousel's Members page: the count and the members, each a link to their profile. Changing roles and the
/// leaderboard are on the web for now.
struct WallMembersPage: View {
    let wallId: UUID

    @Environment(InstanceStore.self) private var instances
    @State private var model = WallMembersModel()

    var body: some View {
        BWPage {
            BWPageTitle(WallPage.members.title)
            content
            WebPageCard(path: "\(WallRoute.wall(wallId).webPath)?view=members", message: "Changing roles and the leaderboard are on the web for now.")
        }
        .refreshable { await model.load(wallId, from: service) }
        .task(id: service?.cacheIdentity) { await model.load(wallId, from: service) }
    }

    private var service: (any WallMembersService)? {
        WallMembersServices.current(instances: instances)
    }

    @ViewBuilder
    private var content: some View {
        switch model.state {
        case .loading:
            BWLoadingText()
        case .failed(let message):
            BWEmptyState(title: "Members are not available", message: message) {
                Button("Try again") { Task { await model.load(wallId, from: service) } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
            }
        case .loaded(let members):
            BWStatTile(value: "\(members.count)", label: "Members")
            VStack(spacing: BWSpace.m) {
                ForEach(members) { WallMemberRow(member: $0) }
            }
        }
    }
}
