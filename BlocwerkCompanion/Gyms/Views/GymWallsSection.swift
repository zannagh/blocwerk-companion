import SwiftUI

/// The gym's walls this reader may open.
struct GymWallsSection: View {
    let model: GymPageModel
    let gym: Gym

    /// The walls of the reader's own list, which open with their account.
    @State private var own: Set<UUID>?
    @Environment(\.wallDataSource) private var source
    @Environment(\.openPublicWall) private var openPublicWall
    @Environment(\.openURL) private var openURL
    @Environment(InstanceStore.self) private var instances

    var body: some View {
        if let error = model.wallsError {
            BWNotice(text: error, kind: .danger)
        }
        if !model.walls.isEmpty {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Text("Walls")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                if let own {
                    ForEach(model.walls) { wall in row(wall, own: own) }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .task {
                own = Set((try? await source?.wallList())?.walls.map(\.id) ?? [])
            }
        }
    }

    @ViewBuilder
    private func row(_ wall: GymWall, own: Set<UUID>) -> some View {
        switch GymWallWay(
            to: wall.id, own: own, role: gym.myRole,
            readsPublicWalls: openPublicWall != nil && PublicWallsAPI.offersSection(on: instances.active)) {
        case .member:
            NavigationLink(value: WallRoute.wall(wall.id)) {
                WallCard(wall: WallSummary(id: wall.id, name: wall.name, photoSha: wall.photoSha256, boulderCount: nil))
            }
            .buttonStyle(.plain)
        case .visitor:
            Button { openPublicWall?(PublicWall(id: wall.id, name: wall.name, photoSha: wall.photoSha256)) } label: {
                PlaceRow(symbol: "globe", name: wall.name)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Browse this wall read-only")
        case .web:
            Button {
                if let url = instances.pageURL(WallRoute.wall(wall.id).webPath) {
                    openURL(url)
                }
            } label: {
                PlaceRow(symbol: "globe", name: wall.name, trailing: "arrow.up.right.square")
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens the browser")
        }
    }
}
