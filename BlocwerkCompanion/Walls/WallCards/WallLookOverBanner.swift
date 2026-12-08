import SwiftUI

/// The web's look-over notice on the overview: for admins and moderators the open findings and a way in (the
/// findings answered one by one are on the web, the group actions here); for everyone else that the wall was updated
/// recently. Nothing while none waits.
struct WallLookOverBanner: View {
    let wallId: UUID

    @Environment(\.wallDataSource) private var source
    @Environment(\.openURL) private var openURL
    @Environment(InstanceStore.self) private var instances
    @State private var state: WallLookOver?
    @State private var showsGroups = DebugLaunch.opensLookOverGroups

    var body: some View {
        Group {
            if let state, state.pending {
                VStack(alignment: .leading, spacing: BWSpace.s) {
                    Text(state.canLookOver ? state.headline : "This wall was updated recently.")
                        .bwFont(.button).foregroundStyle(.bwTextHeading)
                    Text(state.canLookOver ? state.hint
                        : "Some boulders may be marked for review until the update has been looked over.")
                        .bwFont(.small).foregroundStyle(.bwTextSecondary)
                    if state.canLookOver, let url = lookOverURL {
                        HStack(spacing: BWSpace.m) {
                            Button(state.openFindings == 0 ? "Finish the look-over" : "Look over the wall") { openURL(url) }
                                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                            if state.openFindings > 1 {
                                Button("Answer in groups") { showsGroups = true }
                                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(BWSpace.l)
                .background(.bwWarningBg, in: .rect(cornerRadius: BWRadius.card))
            } else {
                Color.clear.frame(height: 0)
            }
        }
        .sheet(isPresented: $showsGroups, onDismiss: reload) {
            LookOverGroupsPage(wallId: wallId)
        }
        .task(id: source?.cacheIdentity) {
            guard let source else {
                return
            }
            state = try? await WallCards.service(for: source).lookOver(wallId)
        }
    }

    /// The notice's numbers after the group actions changed them.
    private func reload() {
        guard let source else {
            return
        }
        Task { state = try? await WallCards.service(for: source).lookOver(wallId) }
    }

    private var lookOverURL: URL? {
        instances.pageURL("/walls/\(WallPaths.id(wallId))/look-over")
    }
}
