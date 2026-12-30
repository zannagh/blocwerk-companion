import SwiftUI

/// What a section's page says of the setting plan: when it is reset, and for who runs the gym the day it happened.
struct SectionPlanNote: View {
    let gymId: UUID
    let plan: SectionPlan
    let runs: Bool
    /// The section as read, for the reset to take back.
    let section: SectionBoulders
    @Bindable var model: SectionManageModel

    @Environment(WallLiveCenter.self) private var live
    @State private var asksUndo = false
    @State private var said: String?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if plan.isBeingSet {
                BWNotice(text: "Being set today, \(SettingPlanWords.from(plan.finishBy))")
            } else if let day = plan.day {
                Text("Reset on \(SettingPlanWords.day(day))").bwFont(.button).foregroundStyle(.bwTextHeading)
            }
            if runs, plan.isBeingSet {
                undo
            }
            if let said {
                BWNotice(text: said, kind: .success)
            }
            if runs {
                NavigationLink(plan.day == nil ? "Choose the next date" : "Change the date", value: WallRoute.gymPlan(gymId))
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var undo: some View {
        Text("Reset this morning, \(SectionSet.count(plan.resetToday).lowercased()) went to the archive")
            .bwFont(.secondary).foregroundStyle(.bwText)
        if let error = model.error {
            BWNotice(text: error, kind: .danger)
        }
        if let last = section.lastReset {
            Button("Undo, we changed the plan") { asksUndo = true }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                .disabled(model.isBusy)
                .confirmationDialog(Self.question(last, of: plan.name), isPresented: $asksUndo, titleVisibility: .visible) {
                    Button("Bring them back") { bringBack(last) }
                }
        }
    }

    private func bringBack(_ reset: SectionLastReset) {
        Task {
            if await model.undo(reset) {
                said = model.said
                live.bump(section.id)
            }
            if let words = model.error ?? model.said {
                AccessibilityNotification.Announcement(words).post()
            }
        }
    }

    static func question(_ reset: SectionLastReset, of name: String) -> String {
        "Bring the \(SectionSet.count(reset.boulders).lowercased()) back? \(name) then has no date until you choose one."
    }
}
