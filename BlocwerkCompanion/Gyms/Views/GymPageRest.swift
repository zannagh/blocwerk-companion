import SwiftUI

/// The gym's page below its head, with and without a map: the notices and the team, then the sections handed in, adding
/// one, logging by grade, the reader's climbs and the walls.
struct GymPageRest<Sections: View>: View {
    let gym: Gym
    let model: GymPageModel
    let addition: SectionAddModel
    let pad: GradeLogModel
    /// The reader is in a session here.
    let isOpenHere: Bool
    /// A past session is open for logging here: the grades go into it.
    var isLoggingHere = false
    /// The sections, and with them the map, have been read.
    let isReady: Bool
    /// The grade pad under the sections is unfolded.
    @Binding var showsPad: Bool
    /// False where the page says them above its map.
    var showsNotices = true
    let reveal: () -> Void
    let logPast: () -> Void
    @ViewBuilder let sections: Sections

    @Environment(\.openSession) private var openSession
    @Environment(InstanceStore.self) private var instances

    var body: some View {
        if showsNotices, let error = model.error {
            BWNotice(text: error, kind: .danger)
        }
        if showsNotices, gym.isHidden {
            BWNotice(text: GymMapNotice.hidden)
        }
        if isOpenHere, !gym.isHidden {
            sessionHere
        }
        GymTeamRow(gym: gym)
        if isReady {
            settingPlan
            sections
            if gym.myRole != nil, !gym.isHidden {
                GymSectionAdd(gym: model, model: addition)
            }
            if !gym.isHidden {
                logging
                Button("Log a past session", action: logPast)
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
            GymClimbsCard(model: model)
            GymWallsSection(model: model, gym: gym)
            GymWallAddLink(gym: gym)
            if gym.myRole == nil || gym.myRole?.lowercased() == "moderator", !gym.isHidden,
                let claiming = GymServices.service(for: instances) as? any GymClaiming {
                GymClaimCard(gymId: gym.id, gymName: gym.name, service: claiming)
            }
        } else {
            BWLoadingText()
        }
    }

    @ViewBuilder
    private var settingPlan: some View {
        if let plan = model.settingPlan {
            if plan.runs, !gym.isHidden, !plan.sections.isEmpty {
                NavigationLink("Change the setting plan", value: WallRoute.gymPlan(gym.id))
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
            GymPlanCard(gymId: gym.id, plan: plan)
        }
    }

    private var sessionHere: some View {
        HStack(spacing: BWSpace.m) {
            Text("You're in a session here.").bwFont(.secondary).foregroundStyle(.bwText)
            Spacer(minLength: 0)
            if let openSession {
                Button("Go to session", action: openSession)
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
    }

    /// Open where the gym has no sections; under them it is for what stands in none.
    @ViewBuilder
    private var logging: some View {
        if model.sections.isEmpty {
            gradePad
        } else {
            DisclosureGroup(isExpanded: $showsPad) {
                VStack(alignment: .leading, spacing: BWSpace.xl) { gradePad }
                    .padding(.top, BWSpace.m)
            } label: {
                Text("Not in a section? Log by grade")
                    .bwFont(.button)
                    .foregroundStyle(.bwTextHeading)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            }
            .tint(.bwTextSecondary)
        }
    }

    @ViewBuilder
    private var gradePad: some View {
        if gym.syncedFromTopLogger == true {
            BWNotice(text: "You have climbs from this gym that were imported from TopLogger. If you log one of them here again, it may count twice.")
        }
        GradeLogCard(model: pad, canLog: isOpenHere || isLoggingHere, reveal: reveal)
    }
}
