import SwiftUI

/// The danger zone: leave the wall, and for an admin delete it, with the web's typed-name confirmation.
struct WallDangerZoneView: View {
    @Environment(\.wallAdmin) private var service
    @Environment(\.dismiss) private var dismiss
    @State private var model: WallAdminModel
    @State private var typed = ""
    @State private var confirmsLeave = false
    let done: () -> Void

    init(wallId: UUID, done: @escaping () -> Void) {
        _model = State(initialValue: WallAdminModel(wallId: wallId))
        self.done = done
    }

    var body: some View {
        BWPage {
            BWBackTitle(title: "Danger zone")
            if let failure = model.failure {
                BWNotice(text: failure, kind: .danger)
            }
            if let settings = model.settings {
                leaveCard
                if model.isAdmin {
                    deleteCard(settings)
                }
            } else if model.failure == nil {
                BWLoadingText()
            }
        }
        .bwTopBar()
        .disabled(model.isBusy)
        .task { await model.loadSettings(service) }
        .onChange(of: model.isGone) {
            if model.isGone {
                done()
            }
        }
        .confirmationDialog("Leave this wall?", isPresented: $confirmsLeave, titleVisibility: .visible) {
            Button("Leave the wall", role: .destructive) { Task { await model.leave(service) } }
        } message: {
            Text("You lose access until someone invites you again. Your ascents stay.")
        }
    }

    private var leaveCard: some View {
        BWCard(title: "Leave this wall") {
            Text("Take this wall off your list. The owner cannot leave; they delete the wall instead.")
                .bwFont(.small).foregroundStyle(.bwTextSecondary)
            Button("Leave Wall") { confirmsLeave = true }
                .buttonStyle(BWDangerButtonStyle(fullWidth: true))
        }
    }

    private func deleteCard(_ settings: WallSettings) -> some View {
        BWCard(title: "Delete this wall") {
            Text("Deleting a wall removes its boulders, ascents, photos and members for good. This cannot be undone.")
                .bwFont(.small).foregroundStyle(.bwTextSecondary)
            Text("Type \(settings.name) to confirm.").bwFont(.small).foregroundStyle(.bwText)
            BWInputField(title: settings.name, text: $typed)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Button("Delete this wall for good") {
                Task { await model.deleteWall(service, confirmingName: typed) }
            }
            .buttonStyle(BWDangerButtonStyle(fullWidth: true))
            .disabled(typed != settings.name)
        }
    }
}
