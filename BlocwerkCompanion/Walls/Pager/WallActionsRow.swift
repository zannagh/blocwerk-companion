import SwiftUI

/// Invite and Visit under the counts, as on the web: each makes a link on the instance and opens the share sheet.
/// Invite is the wall's own link (the same each time); Visit is one-time and read-only.
struct WallActionsRow: View {
    let wallId: UUID

    @Environment(InstanceStore.self) private var instances
    @State private var actions = WallLinkActions()

    var body: some View {
        HStack(spacing: BWSpace.xl) {
            button(.invite, "Invite", symbol: "square.and.arrow.up", hint: "Shares the wall's invite link")
            button(.visit, "Visit", symbol: "eye", hint: "Shares a one-time visitor link")
        }
        .sheet(item: Bindable(actions).shared) { link in
            ActivityView(items: [link.url])
                .presentationDetents([.medium, .large])
        }
        .bwToast(Bindable(actions).notice)
    }

    private var service: (any WallMembersService)? {
        WallMembersServices.current(instances: instances)
    }

    private func button(_ kind: WallLinkActions.Kind, _ title: String, symbol: String, hint: String) -> some View {
        Button(title, systemImage: symbol) {
            Task { await actions.share(kind, wallId: wallId, service: service) }
        }
        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        .disabled(actions.working != nil || service == nil)
        .overlay { if actions.working == kind { ProgressView() } }
        .accessibilityHint(hint)
    }
}
