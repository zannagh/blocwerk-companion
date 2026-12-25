import SwiftUI

/// "The wall was fully reset": rare and destructive, so a closed line under the usual way to send. It needs a new photo
/// of every panel and the wall's name, as on the web. It stays open with the name until the photos were sent, so that the
/// same button repeats the same thing: "Send" above would send a usual update. It opens again when the instance failed at it.
struct PanelStartOverCard: View {
    let wallName: String
    let plan: PanelPhotoPlan
    let canSend: Bool
    let sentAt: Date?
    /// The last start over was sent and failed on the instance.
    let hasFailed: Bool
    let failure: String?
    let startOver: () -> Void

    @State private var isOpen = false
    @State private var typed = ""

    var body: some View {
        DisclosureGroup(isExpanded: $isOpen) {
            VStack(alignment: .leading, spacing: BWSpace.l) {
                Text("Only when every hold was taken off and the wall was set again. No old hold is looked for or carried over: "
                    + "the new photos get a fresh detection, and every boulder goes to the archive with its sends.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                if let blocker = plan.startOverBlocker {
                    BWNotice(text: blocker, kind: .info)
                } else {
                    confirm
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, BWSpace.m)
        } label: {
            Text("The wall was fully reset?")
                .bwFont(.secondary)
                .foregroundStyle(.bwTextHeading)
                .multilineTextAlignment(.leading)
                .frame(minHeight: 44)
        }
        .tint(.bwTextSecondary)
        .bwCard(padding: BWSpace.xxl)
        .onChange(of: sentAt) {
            if sentAt != nil {
                typed = ""
                isOpen = false
            }
        }
        .onChange(of: hasFailed, initial: true) {
            if hasFailed {
                isOpen = true
            }
        }
    }

    private var isNamed: Bool { typed.names(wallName) }

    @ViewBuilder
    private var confirm: some View {
        Text("Nothing changes on the wall until you review and apply the update. Once applied, it cannot be undone.")
            .bwFont(.small)
            .foregroundStyle(.bwTextSecondary)
        Text("Type \(wallName) to confirm.").bwFont(.small).foregroundStyle(.bwText)
        BWInputField(title: wallName, text: $typed)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        if let failure, isNamed {
            BWNotice(text: failure, kind: .danger)
        }
        Button("Send and start over", action: startOver)
            .buttonStyle(BWDangerButtonStyle(fullWidth: true))
            .disabled(!canSend || !isNamed)
    }
}
