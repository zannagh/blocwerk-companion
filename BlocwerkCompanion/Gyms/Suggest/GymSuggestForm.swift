import SwiftUI

/// The fields of "Suggest a gym".
struct GymSuggestForm: View {
    @Bindable var model: GymSuggestModel

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            field("Name", prompt: "e.g. Blockhaus", text: $model.name)
            field("Street and number (optional)", prompt: "e.g. Musterstr. 1", text: $model.street)
            field("Town", prompt: "e.g. Freiburg", text: $model.town)
            field("Website (optional)", prompt: "https://", text: $model.website)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            VStack(alignment: .leading, spacing: BWSpace.s) {
                label("You and the gym")
                BWSelectField(title: "You and the gym", value: model.relation.words, selection: $model.relation) {
                    ForEach(GymRelation.allCases, id: \.self) { Text($0.words).tag($0) }
                }
            }
            VStack(alignment: .leading, spacing: BWSpace.s) {
                label("Why should we add it?")
                TextField("", text: $model.reason, axis: .vertical)
                    .lineLimit(4...8)
                    .bwFont(.body)
                    .padding(BWSpace.l)
                    .background(.bwInputBg, in: .rect(cornerRadius: BWRadius.md))
                    .overlay { RoundedRectangle(cornerRadius: BWRadius.md).strokeBorder(.bwBorder) }
                    .accessibilityLabel("Why should we add it?")
            }
        }
    }

    private func field(_ title: String, prompt: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            label(title)
            BWInputField(title: prompt, text: text)
                .accessibilityLabel(title)
        }
    }

    /// Read with its field, not on its own.
    private func label(_ text: String) -> some View {
        Text(text).bwFont(.small).foregroundStyle(.bwTextSecondary).accessibilityHidden(true)
    }
}
