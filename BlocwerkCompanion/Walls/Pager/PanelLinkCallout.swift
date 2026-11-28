import SwiftUI

/// The editor's reminder on a multi-panel wall whose holds are not linked across the panels yet, as on the web.
/// Linking and finalizing are editing, so both buttons open the wall on the web.
struct PanelLinkCallout: View {
    let wallId: UUID
    let status: WallLinkStatus

    @Environment(InstanceStore.self) private var instances
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            Text(status.headline)
                .bwFont(.itemName)
                .foregroundStyle(.bwTextHeading)
            Text("A hold visible on two panels is two holds until you link them. Link them and a boulder that spans "
                + "the panels counts once — and survives the next wall update as one hold.")
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
            HStack(spacing: BWSpace.xl) {
                Button("Link holds across panels", action: openWall)
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                Button("Finalize links", action: openWall)
                    .bwFont(.small)
                    .underline()
                    .foregroundStyle(.bwTextSecondary)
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

    private func openWall() {
        if let url = instances.pageURL(WallRoute.wall(wallId).webPath) {
            openURL(url)
        }
    }
}
