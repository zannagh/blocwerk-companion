import SwiftUI

/// The web's look-over notice on the overview: for admins and moderators the open findings and the ways in (one by
/// one, or in groups); for everyone else that the wall was updated recently. While nobody has checked the holds of a new
/// wall's first scan it says that, with the way to the hold editor and "All checked". Nothing while none waits.
struct WallLookOverBanner: View {
    let wallId: UUID
    /// The reader may open the hold editor.
    let mayEditHolds: Bool

    @Environment(\.wallDataSource) private var source
    @State private var state: WallLookOver?
    @State private var showsGroups = DebugLaunch.opensLookOverGroups
    @State private var showsDeck = false
    @State private var isFinishing = false
    @State private var failure: String?

    var body: some View {
        Group {
            if let state, state.pending {
                VStack(alignment: .leading, spacing: BWSpace.s) {
                    Text(state.headline)
                        .bwFont(.button).foregroundStyle(.bwTextHeading)
                    Text(state.hint)
                        .bwFont(.small).foregroundStyle(.bwTextSecondary)
                    if state.canLookOver {
                        FlowRow(spacing: BWSpace.m) { actions(state) }
                            .buttonStyle(BWSecondaryButtonStyle(compact: true))
                            .disabled(isFinishing)
                    }
                    if let failure {
                        Text(failure).bwFont(.small).foregroundStyle(.bwDangerText)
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
        .sheet(isPresented: $showsDeck, onDismiss: reload) {
            LookOverDeckPage(wallId: wallId)
        }
        .task(id: source?.cacheIdentity) {
            guard let source else {
                return
            }
            state = try? await WallCards.service(for: source).lookOver(wallId)
        }
    }

    @ViewBuilder
    private func actions(_ state: WallLookOver) -> some View {
        let isUnchecked = state.uncheckedHolds != nil
        if isUnchecked, mayEditHolds {
            NavigationLink("Check the holds", value: WallRoute.holdEditor(wallId))
        }
        if isUnchecked, state.openFindings == 0 {
            Button("All checked") { Task { await finish() } }
        } else {
            Button(state.openFindings == 0 ? "Finish the look-over" : "Look over the wall") { showsDeck = true }
        }
        if state.openFindings > 1 {
            Button("Answer in groups") { showsGroups = true }
        }
    }

    /// "All checked": nothing is open, so it is not asked again, as on the web.
    private func finish() async {
        guard let source, !isFinishing else {
            return
        }
        isFinishing = true
        defer { isFinishing = false }
        do {
            let cards = WallCards.service(for: source)
            let after = try await cards.finishLookOver(wallId)
            failure = nil
            if let after {
                state = after
            } else {
                state = try? await cards.lookOver(wallId)
            }
        } catch {
            failure = LookOverGroupsModel.message(for: error)
        }
    }

    /// The notice's numbers after the group actions changed them.
    private func reload() {
        guard let source else {
            return
        }
        Task { state = try? await WallCards.service(for: source).lookOver(wallId) }
    }
}
