import SwiftUI

/// Wall Settings › In a gym, for the wall's owner and the gym's admins: the way out. No card for anybody else and on a
/// home wall. Afterwards the owner sees the wall again, and an admin of the gym, who has lost it, the gym.
struct WallGymCard: View {
    @Environment(\.wallAdmin) private var service
    @Environment(\.showWallRoutes) private var showWallRoutes
    @State private var model: WallGymModel
    @State private var confirms = false

    init(wallId: UUID) {
        _model = State(initialValue: WallGymModel(wallId: wallId))
    }

    var body: some View {
        // Something is always there for the read to hang on to.
        VStack(spacing: 0) {
            if let gym = model.gym {
                BWCard(title: "In a gym") {
                    Text("This wall belongs to \(gym.gymName). The gym's admins and moderators run it, and a gym's walls are public.")
                        .bwFont(.secondary).foregroundStyle(.bwText)
                    if let message = model.message {
                        BWNotice(text: message, kind: .danger)
                    }
                    if model.isUnclear {
                        Button("Check again") { Task { await model.checkAgain(service) } }
                            .buttonStyle(.bwSecondary)
                    } else {
                        Button("Take out of the gym") { confirms = true }
                            .buttonStyle(BWDangerButtonStyle(fullWidth: true))
                    }
                }
                .disabled(model.isBusy)
            }
        }
        .task { await model.load(service) }
        .onChange(of: model.message) { _, message in
            if let message {
                AccessibilityNotification.Announcement(message).post()
            }
        }
        .onChange(of: model.left) { _, left in
            if let left {
                showWallRoutes([left.isOwner ? .wall(model.wallId) : .gym(left.gymId)])
            }
        }
        .confirmationDialog(
            "Take this wall out of \(model.gym?.gymName ?? "the gym")?", isPresented: $confirms, titleVisibility: .visible,
            presenting: model.gym
        ) { _ in
            Button("Take it out", role: .destructive) { Task { await model.takeOut(service) } }
            Button("Cancel", role: .cancel) {}
        } message: { gym in
            Text(gym.question)
        }
    }
}
