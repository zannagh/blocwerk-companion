import SwiftUI

/// "Use Kiosk mode on this wall" on the Members page: whether the wall's tablet lists the reader, their PIN there, and the
/// way off it. No card where the instance offers nothing.
struct WallKioskMeCard: View {
    /// The reader's role on the wall; nil when it could not be read.
    let role: WallRole?

    @Environment(\.wallAdmin) private var service
    @State private var model: WallKioskMeModel
    @State private var showsSheet = false
    @State private var confirmsRemoval = false

    init(wallId: UUID, role: WallRole?) {
        self.role = role
        _model = State(initialValue: WallKioskMeModel(wallId: wallId))
    }

    var body: some View {
        // Something is always there for the read to hang on to.
        VStack(spacing: 0) {
            if let presence = model.presence {
                BWCard(title: "Kiosk tablet") {
                    content(presence)
                    if let said = model.said {
                        BWNotice(text: said.words, kind: said.isSaved ? .success : .danger)
                    }
                }
                .disabled(model.isBusy)
            }
        }
        .task { await model.load(service) }
        .onChange(of: model.said) { _, said in
            if let said {
                AccessibilityNotification.Announcement(said.words).post()
            }
        }
        .sheet(isPresented: $showsSheet) {
            WallKioskMeSheet(model: model, role: role, service: service)
        }
        .confirmationDialog(
            "Remove yourself and clear your PIN?", isPresented: $confirmsRemoval, titleVisibility: .visible
        ) {
            Button("Yes, remove me", role: .destructive) { Task { await model.remove(service) } }
            Button("Cancel", role: .cancel) {}
        }
    }

    @ViewBuilder
    private func content(_ presence: KioskPresence) -> some View {
        if presence.appears {
            Text("You appear on this wall's kiosk tablet.").bwFont(.secondary).foregroundStyle(.bwText)
            Text(presence.hasPin
                ? "Only someone who knows your PIN can pick you there."
                : "You have no PIN: anyone at the tablet can pick you.")
                .bwFont(.small).foregroundStyle(.bwTextSecondary)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: BWSpace.m) { buttons(presence) }
                VStack(alignment: .leading, spacing: BWSpace.m) { buttons(presence) }
            }
        } else {
            Button("Use Kiosk mode on this wall") { showsSheet = true }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        }
    }

    @ViewBuilder
    private func buttons(_ presence: KioskPresence) -> some View {
        Button(presence.hasPin ? "Change PIN" : "Set a PIN") { showsSheet = true }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
        Button("Remove me") { confirmsRemoval = true }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
    }
}
