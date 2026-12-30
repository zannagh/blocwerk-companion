import SwiftUI

/// What holds for the whole gym: by when setting is usually finished, and its time zone.
struct SettingPlanGymCard: View {
    let plan: GymSettingPlan
    let model: SettingPlanModel

    /// As picked, until it is saved.
    @State private var usual: ClockTime?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            SettingPlanTimePicker(title: "We usually have finished setting by", time: usual ?? plan.usualFinishBy) { usual = $0 }
            if let usual, usual != plan.usualFinishBy {
                Button("Save this time") { Task { await model.saveUsualFinish(usual) } }
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                    .disabled(model.isBusy)
            }
            Picker("The gym's time zone", selection: Binding(get: { model.zone }, set: { model.pick(zone: $0) })) {
                ForEach(zones, id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.navigationLink)
            .bwFont(.secondary)
            .frame(minHeight: 44)
            Text("The time zone is saved with the next date you save.").bwFont(.small).foregroundStyle(.bwTextSecondary)
            if model.errorAt == .gym, let error = model.error {
                BWNotice(text: error, kind: .danger)
            }
        }
        .bwCard(padding: BWSpace.xl)
    }

    /// The one shown is always among them, so the picker never shows an empty choice.
    private var zones: [String] {
        let known = TimeZone.knownTimeZoneIdentifiers
        return known.contains(model.zone) ? known : [model.zone] + known
    }
}
