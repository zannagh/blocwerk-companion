import SwiftUI

/// The editor's reminder on a multi-panel wall whose holds are not linked across the panels yet, as on the web.
/// "Link holds across panels" opens the link tool; "Finalize links" hides the reminder until the next wall update.
struct PanelLinkCallout: View {
    let wallId: UUID
    let status: WallLinkStatus
    /// Called after the links were finalized, with the sentence to show; the wall reads its facts again.
    let finalized: (String) async -> Void

    @Environment(InstanceStore.self) private var instances
    @State private var isBusy = false
    @State private var failure: String?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            Text(status.headline)
                .bwFont(.itemName)
                .foregroundStyle(.bwTextHeading)
            Text("A hold visible on two panels is two holds until you link them. Link them and a boulder that spans "
                + "the panels counts once — and survives the next wall update as one hold.")
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
            if let failure {
                BWNotice(text: failure, kind: .danger)
            }
            HStack(spacing: BWSpace.xl) {
                NavigationLink(value: WallRoute.panelLinks(wallId)) {
                    Text(PanelLinkText.title)
                }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                Button("Finalize links") { Task { await finalize() } }
                    .bwFont(.small)
                    .underline()
                    .foregroundStyle(.bwTextSecondary)
                    .disabled(isBusy)
                    .accessibilityHint("Hides this reminder until the wall is updated again. The linking tool stays reachable.")
            }
        }
        .padding(BWSpace.xxl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(status.linkCount == 0 ? Color.bwWarningBg : .bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
        .overlay {
            RoundedRectangle(cornerRadius: BWRadius.card)
                .strokeBorder(status.linkCount == 0 ? Color.bwWarningText.opacity(0.5) : .bwBorder)
        }
    }

    private func finalize() async {
        isBusy = true
        defer { isBusy = false }
        if DebugLaunch.usesWallFixtures {
            await finalized(PanelLinkText.finalized)
            return
        }
        guard let client = instances.client else {
            failure = "Sign in to finalize the links."
            return
        }
        do {
            _ = try await client.finalizeHoldLinks(wallId, true)
            failure = nil
            await finalized(PanelLinkText.finalized)
        } catch {
            failure = PanelLinkText.message(for: error)
        }
    }
}
