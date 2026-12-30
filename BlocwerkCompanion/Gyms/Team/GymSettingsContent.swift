import SwiftUI

/// What `GymSettingsPage` shows once it knows where to read.
struct GymSettingsContent: View {
    @State private var model: GymSettingsModel
    @State private var invitations: GymInvitationsModel
    @State private var bars: GymBarsModel

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth

    init(gymId: UUID, service: any GymService) {
        _model = State(initialValue: GymSettingsModel(gymId: gymId, service: service))
        _invitations = State(initialValue: GymInvitationsModel(gymId: gymId, service: service))
        _bars = State(initialValue: GymBarsModel(gymId: gymId, service: service))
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
                    Button("Try again") { Task { await load() } }
                        .buttonStyle(BWPrimaryButtonStyle(compact: true))
                }
            } else {
                BWLoadingText()
            }
        }
        .bwTopBar()
        .scrollDismissesKeyboard(.interactively)
        .refreshable { await load() }
        .task { await load() }
        .onChange(of: model.said) { announce(model.said) }
        .onChange(of: model.error) { announce(model.error) }
        .onChange(of: invitations.said) { announce(invitations.said) }
        .onChange(of: invitations.error) { announce(invitations.error) }
        .onChange(of: bars.said) { announce(bars.said) }
        .onChange(of: bars.error) { announce(bars.error) }
        .onChange(of: model.hasLeft) {
            if model.hasLeft {
                dismiss()
            }
        }
    }

    /// What only the gym's admins may read comes after the reader's role.
    private func load() async {
        await model.load()
        if model.isAdmin {
            await invitations.load()
            await bars.load()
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
        if model.isAdmin, !gym.isHidden, invitations.isOffered {
            GymInviteCard(model: invitations)
        }
        if model.isAdmin, bars.shows {
            GymBarredCard(model: bars)
        }
        webCard(gym)
    }

    /// What only the web can change.
    @ViewBuilder
    private func webCard(_ gym: GymDetails) -> some View {
        if let url = instances.pageURL(WallRoute.gymSettings(gym.id).webPath) {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Text(webWords(gym))
                    .bwFont(.small).foregroundStyle(.bwTextSecondary)
                Button("Open on the web") { openURL(url) }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .accessibilityHint("Opens the browser")
            }
        }
    }

    private func webWords(_ gym: GymDetails) -> String {
        var more: [String] = []
        if model.isAdmin {
            if gym.climbersAddBoulders == nil {
                more.append("what climbers can do")
            }
            if invitations.isUnsupported {
                more.append("invitations")
            }
            if bars.isUnsupported {
                more.append("barred people")
            }
        }
        guard let last = more.popLast() else {
            return "The gym's grades are on the web."
        }
        return (["The gym's grades"] + more).joined(separator: ", ") + " and \(last) are on the web."
    }

    private func announce(_ words: String?) {
        if let words {
            AccessibilityNotification.Announcement(words).post()
        }
    }
}
