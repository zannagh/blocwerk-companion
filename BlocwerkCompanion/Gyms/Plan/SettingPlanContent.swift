import SwiftUI

/// What `SettingPlanPage` shows once it knows where to read.
struct SettingPlanContent: View {
    @State private var model: SettingPlanModel
    @State private var bulkDay: CalendarDay?

    init(gymId: UUID, service: any GymService) {
        _model = State(initialValue: SettingPlanModel(gymId: gymId, service: service))
    }

    var body: some View {
        BWPage {
            if let plan = model.plan {
                loaded(plan)
            } else if model.isMissing {
                BWPageTitle("Setting plan")
                BWEmptyState(message: "There is no setting plan to change here.")
            } else if let error = model.readError {
                BWEmptyState(title: "The setting plan is not available", message: error) {
                    Button("Try again") { Task { await model.load() } }
                        .buttonStyle(BWPrimaryButtonStyle(compact: true))
                }
            } else {
                BWLoadingText()
            }
        }
        .bwTopBar()
        .refreshable { await model.load() }
        .task { await model.load() }
        .onChange(of: model.said) { announce(model.said) }
        .onChange(of: model.error) { announce(model.error) }
    }

    @ViewBuilder
    private func loaded(_ plan: GymSettingPlan) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.xs) {
            BWPageTitle("Setting plan")
            Text(model.gymName).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
        }
        Text("The boulders of a section go to the archive at 5 in the morning of its date.")
            .bwFont(.secondary).foregroundStyle(.bwTextSecondary)
        if let error = model.readError {
            BWNotice(text: error, kind: .danger)
        }
        SettingPlanGymCard(plan: plan, model: model)
        if plan.sections.isEmpty {
            BWEmptyState(message: "This gym has no open section.")
        } else if model.ticked.isEmpty {
            Text("One date for several sections: tick them.").bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
        ForEach(plan.sections) { section in
            SettingPlanRow(section: section, today: plan.today, model: model)
        }
        if !model.ticked.isEmpty {
            several(plan)
        }
        if let said = model.said {
            BWNotice(text: said, kind: .success)
        }
    }

    private func several(_ plan: GymSettingPlan) -> some View {
        let tomorrow = plan.today.adding(days: 1)
        let day = max(bulkDay ?? tomorrow, tomorrow)
        return VStack(alignment: .leading, spacing: BWSpace.m) {
            Text(model.tickedNames).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
            SettingPlanDayPicker(title: "Date for the ticked sections", day: day, first: tomorrow) { bulkDay = $0 }
            Button("Set for \(SettingPlanWords.sections(model.ticked.count))") {
                Task { await model.setTicked(on: day) }
            }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            .disabled(model.isBusy)
            if model.errorAt == .several, let error = model.error {
                BWNotice(text: error, kind: .danger)
            }
        }
        .bwCard(padding: BWSpace.xl)
    }

    private func announce(_ words: String?) {
        if let words {
            AccessibilityNotification.Announcement(words).post()
        }
    }
}
