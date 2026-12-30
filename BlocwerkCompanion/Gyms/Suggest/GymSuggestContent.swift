import SwiftUI

/// What `GymSuggestPage` shows once it knows where to send.
struct GymSuggestContent: View {
    @State private var model: GymSuggestModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(InstanceStore.self) private var instances

    init(service: any GymService) {
        _model = State(initialValue: GymSuggestModel(service: service))
    }

    var body: some View {
        BWPage {
            if model.isUnsupported {
                unsupported
            } else {
                form
            }
        }
        .bwTopBar()
        .scrollDismissesKeyboard(.interactively)
        .refreshable { await model.load() }
        .task { await model.load() }
        .onChange(of: model.name) { model.changed() }
        .onChange(of: model.town) { model.changed() }
        .onChange(of: model.said) { announce(model.said) }
        .onChange(of: model.error) { announce(model.error) }
    }

    @ViewBuilder
    private var form: some View {
        BWPageTitle("Suggest a gym")
        Text("We look at every suggestion before a gym appears. Once it is added, you run it: you can add its walls "
            + "and choose who helps you.")
            .bwFont(.secondary).foregroundStyle(.bwTextSecondary)
        GymSuggestForm(model: model)
        if let error = model.error {
            BWNotice(text: error, kind: .danger)
        }
        if let said = model.said {
            BWNotice(text: said, kind: .success)
        }
        buttons
        if let error = model.readError {
            BWNotice(text: error, kind: .danger)
        }
        if !model.suggestions.isEmpty {
            GymSuggestionList(model: model)
        }
    }

    /// An older instance: the website may still take it.
    @ViewBuilder
    private var unsupported: some View {
        BWPageTitle("Suggest a gym")
        BWEmptyState(message: "This instance takes no suggestions from the app.")
        if let url = instances.pageURL(WallRoute.suggestGym.webPath) {
            Button("Open on the web") { openURL(url) }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                .accessibilityHint("Opens the browser")
        }
    }

    @ViewBuilder
    private var buttons: some View {
        if let similar = model.similar {
            GymSimilarList(gyms: similar, town: model.town)
            Button {
                // The keyboard would stay over half of a small screen, and over what came of it.
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                Task { await model.send() }
            } label: {
                Text(similar.isEmpty ? "Send the suggestion" : "None of these: send the suggestion")
                    .multilineTextAlignment(.center)
            }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            .disabled(!model.isComplete || model.isBusy)
        } else {
            Button("Continue") { Task { await model.check() } }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                .disabled(!model.isComplete || model.isBusy)
        }
        Button("Cancel") { dismiss() }
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
    }

    private func announce(_ words: String?) {
        if let words {
            AccessibilityNotification.Announcement(words).post()
        }
    }
}
