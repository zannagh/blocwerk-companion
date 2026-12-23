import SwiftUI

/// The gym's walls this reader may open.
struct GymWallsSection: View {
    let model: GymPageModel
    let gym: Gym

    /// The walls of the reader's own list, which open with their account; nil until it was read.
    @State private var own: Set<UUID>?
    /// The list could not be read: which walls are the reader's is not known, so none is offered read-only.
    @State private var isUnknown = false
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
                } else if isUnknown {
                    BWNotice(text: "Could not check which of these walls are yours.", kind: .danger)
                    Button("Try again") { Task { await readOwn() } }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .task(id: model.loads) { await readOwn() }
        }
    }

    private func readOwn() async {
        let read = await GymWallWay.ownWalls(from: source)
        guard !Task.isCancelled else {
            return
        }
        (own, isUnknown) = (read ?? own, read == nil)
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
