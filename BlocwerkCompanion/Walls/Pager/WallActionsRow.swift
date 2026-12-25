import SwiftUI

/// Invite and Visit under the counts, as on the web: each makes a link on the instance and opens the share sheet.
/// Invite is the wall's own link (the same each time); Visit is one-time and read-only.
struct WallActionsRow: View {
    let wallId: UUID

    @Environment(InstanceStore.self) private var instances
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var actions = WallLinkActions()

    var body: some View {
        layout {
            button(.invite, "Invite", symbol: "square.and.arrow.up", hint: "Shares the wall's invite link")
            button(.visit, "Visit", symbol: "eye", hint: "Shares a one-time visitor link")
        }
        .sheet(item: Bindable(actions).shared) { link in
            VStack(spacing: 0) {
                if let note = link.note {
                    Text(note)
                        .bwFont(.secondary)
                        .foregroundStyle(.bwText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(BWSpace.xxl)
                }
                ActivityView(items: [link.url])
            }
            .presentationDetents([.medium, .large])
        }
        .bwToast(Bindable(actions).notice)
    }

    /// The largest text needs a line for each.
    private var layout: AnyLayout {
        textSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: BWSpace.xl)) : AnyLayout(HStackLayout(spacing: BWSpace.xl))
    }

    private var service: (any WallMembersService)? {
        WallMembersServices.current(instances: instances)
    }

    private func button(_ kind: WallLinkKind, _ title: String, symbol: String, hint: String) -> some View {
        Button(title, systemImage: symbol) {
            Task { await actions.share(kind, wallId: wallId, service: service) }
        }
        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        .disabled(actions.working != nil || service == nil)
        .overlay { if actions.working == kind { ProgressView() } }
        .accessibilityHint(hint)
    }
}
