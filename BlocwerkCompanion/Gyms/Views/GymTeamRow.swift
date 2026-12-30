import SwiftUI

/// For the people who run the gym, also a hidden one: their role, its settings, and its reports, which are on the web. A
/// notification about a new report leads to the gym's page.
struct GymTeamRow: View {
    let gym: Gym

    @Environment(InstanceStore.self) private var instances
    @Environment(\.openURL) private var openURL

    var body: some View {
        if let role = gym.teamRole {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Text("You are its \(role)").bwFont(.secondary).foregroundStyle(.bwTextSecondary)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: BWSpace.m) { pages }
                    VStack(alignment: .leading, spacing: BWSpace.m) { pages }
                }
            }
        }
    }

    @ViewBuilder
    private var pages: some View {
        NavigationLink("Settings", value: WallRoute.gymSettings(gym.id))
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
            .accessibilityIdentifier("gym-settings")
        if let url = instances.pageURL("/gyms/\(gym.id.uuidString.lowercased())/reports") {
            Button("Reports") { openURL(url) }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .accessibilityHint("Opens the browser")
        }
    }
}
