import SwiftUI

/// Wall Settings › Public wall, for the owner: whether anyone may read the wall without an account. Going public needs
/// each of the three points; going private is one tap. No card where the instance offers nothing.
struct PublicWallCard: View {
    @Environment(InstanceStore.self) private var instances
    @State private var model: PublicWallModel

    init(wallId: UUID) {
        _model = State(initialValue: PublicWallModel(wallId: wallId))
    }

    var body: some View {
        // Something is always there for the read to hang on to.
        VStack(spacing: 0) {
            if model.isShown {
                BWCard(title: "Public wall") {
                    content
                    if let message = model.message {
                        Text(message).bwFont(.small).foregroundStyle(.bwTextSecondary)
                    }
                }
                .disabled(model.isBusy)
            }
        }
        .task { await model.load(from: service) }
        .onChange(of: model.message) { _, message in
            if let message {
                AccessibilityNotification.Announcement(message).post()
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if model.isUnclear {
            BWNotice(text: "It could not be read whether this wall is public now.", kind: .danger)
            Button("Check again") { Task { await model.load(from: service) } }
                .buttonStyle(.bwSecondary)
        } else if let setting = model.setting {
            if setting.isPublic {
                publicWall(setting)
            } else if model.isConfirming {
                PublicWallConfirmation(model: model) { Task { await model.makePublic(with: service) } }
            } else {
                blurb("This wall is private: only its members and people with a share link can read it. You can make it "
                    + "public, so anyone can read it without an account.")
                Button("Make this wall public…") { model.startConfirming() }
                    .buttonStyle(.bwSecondary)
            }
        }
    }

    @ViewBuilder
    private func publicWall(_ setting: PublicWallSetting) -> some View {
        if setting.switchedOn == false {
            blurb("This wall was made public, but public walls are switched off on this server, so nobody reads it without "
                + "an account now. Make it private, so it stays private if public walls are switched on again.")
        } else {
            blurb("This wall is public. \(PublicWallChecklist.visitorsSeeText)")
            if let shown = setting.leaderboardShown {
                WallToggleRow(
                    title: "Visitors can see the leaderboard",
                    hint: "With members' hardest send and score. Members who don't share their info appear on it under a "
                        + "made-up name, or not at all if they chose that.",
                    isOn: shown
                ) { on in Task { await model.showLeaderboard(on, with: service) } }
            }
        }
        Button("Make this wall private") { Task { await model.makePrivate(with: service) } }
            .buttonStyle(.bwSecondary)
    }

    private func blurb(_ text: String) -> some View {
        Text(text).bwFont(.secondary).foregroundStyle(.bwText)
    }

    private var service: (any PublicWallService)? {
        PublicWallServices.current(instances: instances)
    }
}
