import SwiftUI

/// One section on the setting plan's page.
struct SettingPlanRow: View {
    let section: SectionPlan
    /// The day on the gym's clock.
    let today: CalendarDay
    let model: SettingPlanModel

    /// As picked, until the plan itself says something else.
    @State private var draft: SettingPlanDraft

    init(section: SectionPlan, today: CalendarDay, model: SettingPlanModel) {
        self.section = section
        self.today = today
        self.model = model
        _draft = State(initialValue: SettingPlanDraft(section))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            tick
            Text(Self.status(of: section)).bwFont(.small).foregroundStyle(.bwTextSecondary)
            if let day = draft.day {
                dates(day)
            } else {
                Button("Choose a date") { draft.day = today.adding(days: 1) }
                    .accessibilityLabel("Choose a date for \(section.name)")
            }
            if model.errorAt == .section(section.sectionId), let error = model.error {
                BWNotice(text: error, kind: .danger)
            }
            buttons
        }
        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        .disabled(model.isBusy)
        .bwCard(padding: BWSpace.xl)
        .onChange(of: section) { draft = SettingPlanDraft(section) }
    }

    private var tick: some View {
        let isTicked = model.ticked.contains(section.sectionId)
        return Button {
            model.tick(section.sectionId, !isTicked)
        } label: {
            HStack(spacing: BWSpace.m) {
                Image(systemName: isTicked ? "checkmark.square.fill" : "square")
                    .foregroundStyle(isTicked ? .bwAccent : .bwTextSecondary)
                    .accessibilityHidden(true)
                Text(section.name).bwFont(.itemName).foregroundStyle(.bwTextHeading)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isTicked ? .isSelected : [])
    }

    @ViewBuilder
    private func dates(_ day: CalendarDay) -> some View {
        SettingPlanDayPicker(title: "Next reset", day: day, first: min(day, today.adding(days: 1))) { draft.day = $0 }
        if let own = draft.finishBy {
            SettingPlanTimePicker(title: "Finished by, this date", time: own) { draft.finishBy = $0 }
            Button("Use the usual time") { draft.finishBy = nil }
        } else {
            Button("Own finishing time") { draft.finishBy = section.finishBy }
        }
    }

    @ViewBuilder
    private var buttons: some View {
        if let day = draft.day, draft.differs(from: section) {
            Button("Save \(SettingPlanWords.day(day))") {
                Task { await model.set([section.sectionId], on: day, finishBy: draft.finishBy, at: .section(section.sectionId)) }
            }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            .accessibilityLabel("Save \(SettingPlanWords.day(day)) for \(section.name)")
        }
        if draft.differs(from: section) {
            Button("Cancel") { draft = SettingPlanDraft(section) }
                .accessibilityLabel("Cancel the change to \(section.name)")
        }
        if section.day != nil {
            Button("Take off") { Task { await model.clear(section.sectionId) } }
                .accessibilityLabel("Take the date off \(section.name)")
        } else if let next = section.suggestion {
            Text("Last time it was \(SettingPlanWords.weeks(next.weeks)).").bwFont(.small).foregroundStyle(.bwTextSecondary)
            Button("Take \(SettingPlanWords.day(next.day))") {
                Task { await model.set([section.sectionId], on: next.day, finishBy: nil, at: .section(section.sectionId)) }
            }
            .accessibilityLabel("Take \(SettingPlanWords.day(next.day)) for \(section.name)")
        }
    }

    static func status(of section: SectionPlan) -> String {
        (section.isBeingSet ? "Reset this morning. " : "")
            + (section.day.map { "Reset on \(SettingPlanWords.day($0)), finished by \(section.finishBy.said)" } ?? "No next date")
    }
}
