import SwiftUI

/// What `GymSettingsPage` shows once it knows where to read.
struct GymSettingsContent: View {
    @State private var model: GymSettingsModel

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth

    init(gymId: UUID, service: any GymService) {
        _model = State(initialValue: GymSettingsModel(gymId: gymId, service: service))
    }

    var body: some View {
        BWPage {
            if let gym = model.gym {
                loaded(gym)
            } else if model.isMissing {
                BWPageTitle("Gym settings")
                BWEmptyState(message: "Gym not found.")
            } else if let error = model.readError {
                BWEmptyState(title: "The gym's settings are not available", message: error) {
                    Button("Try again") { Task { await model.load() } }
                        .buttonStyle(BWPrimaryButtonStyle(compact: true))
                }
            } else {
                BWLoadingText()
            }
        }
        .bwTopBar()
        .scrollDismissesKeyboard(.interactively)
        .refreshable { await model.load() }
        .task { await model.load() }
        .onChange(of: model.said) { announce(model.said) }
        .onChange(of: model.error) { announce(model.error) }
        .onChange(of: model.hasLeft) {
            if model.hasLeft {
                dismiss()
            }
        }
    }

    @ViewBuilder
    private func loaded(_ gym: GymDetails) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.xs) {
            BWPageTitle("Gym settings")
            Text(gym.name).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
        }
        if let error = model.readError {
            BWNotice(text: error, kind: .danger)
        }
        if model.isAdmin {
            GymDetailsCard(model: model)
            if let isOn = gym.climbersAddBoulders {
                GymClimbersCard(model: model, isOn: isOn)
            }
        }
        GymTeamCard(model: model, readerId: auth.readerId)
        webCard(gym)
    }

    /// What only the web can change.
    @ViewBuilder
    private func webCard(_ gym: GymDetails) -> some View {
        if let url = instances.pageURL(WallRoute.gymSettings(gym.id).webPath) {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Text(model.isAdmin
                    ? "Invitations, grades, who can climb here and barred people are on the web."
                    : "The gym's grades are on the web.")
                    .bwFont(.small).foregroundStyle(.bwTextSecondary)
                Button("Open on the web") { openURL(url) }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .accessibilityHint("Opens the browser")
            }
        }
    }

    private func announce(_ words: String?) {
        if let words {
            AccessibilityNotification.Announcement(words).post()
        }
    }
}
