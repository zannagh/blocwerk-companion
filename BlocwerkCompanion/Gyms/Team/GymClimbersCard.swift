import SwiftUI

/// "What climbers can do", for the gym's admins, in the website's words.
struct GymClimbersCard: View {
    let model: GymSettingsModel
    let isOn: Bool

    var body: some View {
        BWCard(title: "What climbers can do") {
            Toggle(
                "Climbers can add boulders and mark them as gone",
                isOn: Binding(get: { isOn }, set: { on in Task { await model.setClimbersAddBoulders(on) } }))
                .toggleStyle(.switch)
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
                .disabled(model.isBusy)
            Text("On, everybody who is signed in can add up to 20 boulders a day to your sections, change their own, "
                + "and mark any boulder as gone, up to 40 a day. A boulder that is gone goes to the archive with "
                + "everything people wrote, and your team can bring it back. Sections, and the names and grades of other "
                + "people's boulders, stay with your team.")
                .bwFont(.small).foregroundStyle(.bwTextSecondary)
            GymSettingsNotice(model: model, place: .climbers)
        }
    }
}
