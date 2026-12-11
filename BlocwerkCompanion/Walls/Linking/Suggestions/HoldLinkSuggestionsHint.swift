import SwiftUI

/// The wall admin's one-line hint on the overview, as on the web: holds of two photos that sit on the same spot of the 3D
/// model but are not linked. Review opens the list in place; nothing shows without suggestions.
struct HoldLinkSuggestionsHint: View {
    let wallId: UUID
    let model: HoldLinkSuggestionsModel
    /// The panels' photo shas, for the crops.
    let shas: [UUID: String]
    /// Called after a pair was linked: the wall reads its link facts again.
    let linked: () async -> Void

    var body: some View {
        if model.showsHint {
            VStack(alignment: .leading, spacing: BWSpace.l) {
                HStack(spacing: BWSpace.m) {
                    Text(model.hintText).bwFont(.secondary).foregroundStyle(.bwText)
                    Spacer()
                    Button(model.isOpen ? "Hide" : "Review") { model.isOpen.toggle() }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    Button("Hide this hint", systemImage: "xmark") { model.isDismissed = true }
                        .labelStyle(.iconOnly)
                        .foregroundStyle(.bwTextSecondary)
                }
                if model.isOpen {
                    if let failure = model.failure {
                        BWNotice(text: failure, kind: .danger)
                    }
                    ForEach(model.suggestions, id: \.self) { row($0) }
                }
            }
            .bwCard(padding: BWSpace.xl)
            .disabled(model.isBusy)
        }
    }

    private func row(_ suggestion: HoldLinkSuggestion) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            HStack(spacing: BWSpace.m) {
                HoldLinkSuggestionThumb(wallId: wallId, side: suggestion.a, sha: shas[suggestion.a.panelId])
                Text("=").bwFont(.itemName).foregroundStyle(.bwTextSecondary).accessibilityHidden(true)
                HoldLinkSuggestionThumb(wallId: wallId, side: suggestion.b, sha: shas[suggestion.b.panelId])
                VStack(alignment: .leading, spacing: BWSpace.xs) {
                    Text(suggestion.panels).bwFont(.secondary).foregroundStyle(.bwText)
                    Text("\(suggestion.apart) apart on the 3D model").bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
            }
            HStack(spacing: BWSpace.m) {
                Button("Link") {
                    Task {
                        if await model.link(suggestion) {
                            await linked()
                        }
                    }
                }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
                Button("Not the same") { Task { await model.reject(suggestion) } }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
    }
}
