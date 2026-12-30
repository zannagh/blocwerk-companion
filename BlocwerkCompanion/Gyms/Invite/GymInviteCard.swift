import SwiftUI
import UIKit

/// "Invite somebody", for the gym's admins, in the website's words.
struct GymInviteCard: View {
    @Bindable var model: GymInvitationsModel

    @State private var isCopied = false
    @State private var takingBack: GymInvitation?

    var body: some View {
        BWCard(title: "Invite somebody") {
            Text("Send them the link. Whoever opens it first and accepts gets the role, so send it only to the person you "
                + "mean. It works once, for 7 days.")
                .bwFont(.small).foregroundStyle(.bwTextSecondary)
            BWSelectField(title: "Role", value: model.role.rawValue, selection: $model.role) {
                ForEach(GymTeamRole.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .disabled(model.isBusy)
            Button("Make a link") { Task { await model.invite() } }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
                .disabled(model.isBusy)
            if let link = model.link {
                Text("\(model.linkRole.rawValue) link").bwFont(.secondary).foregroundStyle(.bwText)
                made(link)
            }
            notices
            ForEach(model.open) { row($0) }
        }
        .onChange(of: model.link) { isCopied = false }
        .confirmationDialog(
            "Take this invitation back?", isPresented: asks, titleVisibility: .visible, presenting: takingBack
        ) { invitation in
            Button("Take back", role: .destructive) { Task { await model.takeBack(invitation) } }
        } message: { _ in
            Text("Its link stops working.")
        }
    }

    @ViewBuilder
    private var notices: some View {
        if let error = model.error {
            BWNotice(text: error, kind: .danger)
        }
        if let error = model.readError {
            BWNotice(text: error, kind: .danger)
        }
        if let said = model.said {
            BWNotice(text: said, kind: .success)
        }
    }

    @ViewBuilder
    private func made(_ link: GymInvitationLink) -> some View {
        Text(link.url.absoluteString)
            .bwFont(.small)
            .foregroundStyle(.bwText)
            .textSelection(.enabled)
            .accessibilityLabel("Invitation link")
            .accessibilityValue(link.url.absoluteString)
        ShareLink(item: link.url) { Label("Share link", systemImage: "square.and.arrow.up") }
            .buttonStyle(BWPrimaryButtonStyle(compact: true))
        Button("Copy link") {
            UIPasteboard.general.string = link.url.absoluteString
            isCopied = true
            AccessibilityNotification.Announcement("Copied to clipboard").post()
        }
        .buttonStyle(BWSecondaryButtonStyle(compact: true))
        if isCopied {
            Text("Copied to clipboard").bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
    }

    /// One below the other, so that the largest text still fits.
    private func row(_ invitation: GymInvitation) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text(invitation.words).bwFont(.secondary).foregroundStyle(.bwText)
            Button("Take back") { takingBack = invitation }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .disabled(model.isBusy)
                .accessibilityHint(invitation.words)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, BWSpace.s)
    }

    private var asks: Binding<Bool> {
        Binding(get: { takingBack != nil }, set: { if !$0 { takingBack = nil } })
    }
}
