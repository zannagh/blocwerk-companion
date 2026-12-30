import SwiftUI

/// Above a gym's sections: logging by grade, for what stands in none of them. Folded while there are sections.
struct GymLogBox: View {
    let gym: Gym
    let pad: GradeLogModel
    let hasSections: Bool
    /// Climbs can go into a session here: one that is open, or a past one open for logging.
    let canLog: Bool
    @Binding var isOpen: Bool
    let reveal: () -> Void
    let logPast: () -> Void

    var body: some View {
        if !gym.isHidden {
            if hasSections {
                DisclosureGroup(isExpanded: $isOpen) {
                    VStack(alignment: .leading, spacing: BWSpace.xl) { content }
                        .padding(.top, BWSpace.m)
                } label: {
                    Text("Not in a section? Log by grade")
                        .bwFont(.button)
                        .foregroundStyle(.bwTextHeading)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                .tint(.bwTextSecondary)
            } else {
                content
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if gym.syncedFromTopLogger == true {
            BWNotice(text: "You have climbs from this gym that were imported from TopLogger. If you log one of them here again, it may count twice.")
        }
        GradeLogCard(model: pad, canLog: canLog, reveal: reveal)
        Button("Log a past session", action: logPast)
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
    }
}
