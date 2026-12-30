import SwiftUI

/// "Name and address", for the gym's admins.
struct GymDetailsCard: View {
    @Bindable var model: GymSettingsModel

    var body: some View {
        BWCard(title: "Name and address") {
            field("Name", text: $model.name)
            field("Address", text: $model.address)
            Button("Save") { Task { await model.save() } }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
                .disabled(model.isBusy)
            GymSettingsNotice(model: model, place: .details)
        }
    }

    private func field(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text(title).bwFont(.small).foregroundStyle(.bwTextSecondary).accessibilityHidden(true)
            BWInputField(title: title, text: text)
        }
    }
}
