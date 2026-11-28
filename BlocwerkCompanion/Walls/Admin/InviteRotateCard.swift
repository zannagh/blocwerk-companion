import SwiftUI

/// For an admin: a new invite link, when the old one went somewhere it should not have. The old link stops working;
/// members who joined stay.
struct InviteRotateCard: View {
    let newLink: WallShareLink?
    let rotate: () -> Void

    @State private var confirms = false

    var body: some View {
        BWCard(title: "Invite link") {
            Text("Share the link with Invite on the wall page. If it reached someone it should not have, make a new one.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            if let newLink {
                Text(newLink.url.absoluteString).bwFont(.small).foregroundStyle(.bwText).textSelection(.enabled)
                ShareLink(item: newLink.url) { Label("Share the new link", systemImage: "square.and.arrow.up") }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
            }
            Button("New invite link", systemImage: "arrow.triangle.2.circlepath") { confirms = true }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
        .confirmationDialog("Make a new invite link?", isPresented: $confirms, titleVisibility: .visible) {
            Button("Make a new link", role: .destructive, action: rotate)
        } message: {
            Text("The current link stops working. People who already joined stay members.")
        }
    }
}
