import SwiftUI

/// "Run this gym", for its team alone, also of a hidden one: the setting plan, reports, sections, the map and the settings.
struct GymTeamBox: View {
    let gym: Gym
    let plan: GymSettingPlan?
    /// The page's reads: the open reports are counted again with them.
    let loads: Int
    let hasMap: Bool
    let service: any GymService

    @State private var openReports = 0
    @Environment(InstanceStore.self) private var instances
    @Environment(\.openURL) private var openURL

    var body: some View {
        if let role = gym.teamRole {
            VStack(alignment: .leading, spacing: 0) {
                Text("Run this gym")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                rows
                Text("You are its \(role). Only the people who run the gym see this.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                    .padding(.top, BWSpace.m)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .bwCard(padding: BWSpace.xl)
            .task(id: loads) { await countReports() }
        }
    }

    @ViewBuilder
    private var rows: some View {
        if let plan, plan.runs, !gym.isHidden, !plan.sections.isEmpty {
            link(.gymPlan(gym.id), GymTeamLine(icon: "calendar", title: "Setting plan", detail: Self.next(in: plan)), "gym-plan")
        }
        link(.gymReports(gym.id), GymTeamLine(icon: "flag", title: "Reports", count: openReports), "gym-reports")
        if !gym.isHidden {
            link(.gymSections(gym.id), GymTeamLine(icon: "rectangle.grid.1x2", title: "Sections", detail: "Add, rename, close"), "gym-sections")
            if let map = instances.pageURL(WallRoute.gym(gym.id).webPath + "/map") {
                Button { openURL(map) } label: {
                    GymTeamLine(icon: "map", title: hasMap ? "Change the map" : "Draw a map", detail: "In the browser", leaves: true)
                }
                .buttonStyle(.plain)
                Divider()
            }
        }
        link(.gymSettings(gym.id), GymTeamLine(icon: "gearshape", title: "Settings", detail: "Name, address, people"), "gym-settings")
    }

    @ViewBuilder
    private func link(_ route: WallRoute, _ line: GymTeamLine, _ identifier: String) -> some View {
        NavigationLink(value: route) { line }
            .buttonStyle(.plain)
            .accessibilityIdentifier(identifier)
        if route != .gymSettings(gym.id) {
            Divider()
        }
    }

    /// "Next: The Prow, Mon 4 Jan"; nil without a date.
    static func next(in plan: GymSettingPlan) -> String? {
        plan.coming.first.map { next in
            next.isBeingSet ? "Today: \(next.name)" : "Next: \(next.name)" + (next.day.map { ", \(SettingPlanWords.day($0))" } ?? "")
        }
    }

    /// An extra: a read that fails keeps the number that is there.
    private func countReports() async {
        if let open = try? await service.reports(of: gym.id, openOnly: true) {
            openReports = open.count
        }
    }
}
