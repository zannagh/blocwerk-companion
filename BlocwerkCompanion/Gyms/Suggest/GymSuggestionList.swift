import SwiftUI

/// "Your suggestions", newest first, each with where it stands.
struct GymSuggestionList: View {
    let model: GymSuggestModel

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Your suggestions").bwFont(.sectionTitle).foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            ForEach(model.suggestions) { suggestion in
                row(suggestion)
            }
        }
    }

    private func row(_ suggestion: GymSuggestion) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text(suggestion.name).bwFont(.button).foregroundStyle(.bwTextHeading)
            Text(suggestion.address).bwFont(.small).foregroundStyle(.bwTextSecondary)
            Text(suggestion.statusWords).bwFont(.small).foregroundStyle(.bwText)
            if let answer = suggestion.answer {
                Text(answer).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            if let gymId = suggestion.gymId {
                NavigationLink("Open the gym", value: WallRoute.gym(gymId))
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
            if suggestion.status == .pending {
                Button("Take it back") { Task { await model.takeBack(suggestion.id) } }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .disabled(model.isBusy)
                    .accessibilityLabel("Take back \(suggestion.name)")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bwCard(padding: BWSpace.xl)
    }
}
