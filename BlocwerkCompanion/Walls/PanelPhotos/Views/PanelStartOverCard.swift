import SwiftUI

/// "The wall was fully reset": rare and destructive, so a closed line under the usual way to send. It needs a new photo
/// of every panel and the wall's name, as on the web.
struct PanelStartOverCard: View {
    let wallName: String
    let plan: PanelPhotoPlan
    let canSend: Bool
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
    }

    @ViewBuilder
    private var confirm: some View {
        Text("Nothing changes on the wall until you review and apply the update. Once applied, it cannot be undone.")
            .bwFont(.small)
            .foregroundStyle(.bwTextSecondary)
        Text("Type \(wallName) to confirm.").bwFont(.small).foregroundStyle(.bwText)
        BWInputField(title: wallName, text: $typed)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        Button("Send and start over") {
            typed = ""
            isOpen = false
            startOver()
        }
        .buttonStyle(BWDangerButtonStyle(fullWidth: true))
        .disabled(!canSend || typed.trimmingCharacters(in: .whitespacesAndNewlines) != wallName)
    }
}
