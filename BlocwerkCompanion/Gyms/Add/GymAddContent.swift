import SwiftUI

/// What `GymAddPage` shows once it knows where to send. The words are the website's.
struct GymAddContent: View {
    @State private var model: GymAddModel
    @Environment(\.showWallRoutes) private var showWallRoutes
    @Environment(AuthStore.self) private var auth

    init(service: any GymService) {
        _model = State(initialValue: GymAddModel(service: service))
    }

    var body: some View {
        BWPage {
            BWPageTitle("Add a gym")
            Text("A gym is public: everybody finds it by its name and address. You become its maintainer.")
                .bwFont(.secondary).foregroundStyle(.bwTextSecondary)
            field("Name", prompt: "e.g. Blockhaus", text: $model.name).disabled(model.isBusy)
            field("Street and number", prompt: "e.g. Musterstr. 1", text: $model.street).disabled(model.isBusy)
            field("Town", prompt: "e.g. Freiburg", text: $model.town).disabled(model.isBusy)
            if let similar = model.similar {
                GymSimilarList(gyms: similar, town: model.town)
            }
            if let error = model.error {
                BWNotice(text: error, kind: .danger)
            }
            buttons
        }
        .bwTopBar()
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: model.name) { model.changed() }
        .onChange(of: model.town) { model.changed() }
        .onChange(of: model.similar?.map(\.id)) { _, found in
            if let found {
                AccessibilityNotification.Announcement(GymSimilarList.spoken(count: found.count)).post()
            }
        }
        .onChange(of: model.needsTerms) { _, needs in
            if needs {
                Task { await auth.requireTerms(owner: nil, partition: nil, anyOwner: true) }
            }
        }
        .onChange(of: model.error) { _, error in
            if let error {
                AccessibilityNotification.Announcement(error).post()
            }
        }
    }

    @ViewBuilder
    private var buttons: some View {
        if auth.mustAgreeToTerms {
            TermsRequiredButton(action: "add a gym")
        } else if !model.mayNotAdd {
            Button {
                // The keyboard would stay over half of a small screen, and over what came of it.
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                Task { await send() }
            } label: {
                Text(model.buttonWords).multilineTextAlignment(.center)
            }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            .disabled(!model.isComplete || model.isBusy)
        }
        NavigationLink("Suggest a gym instead", value: WallRoute.suggestGym)
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
    }

    private func send() async {
        if model.similar == nil {
            await model.check()
        } else if let id = await model.add() {
            showWallRoutes([.gym(id)])
        }
    }

    private func field(_ title: String, prompt: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text(title).bwFont(.small).foregroundStyle(.bwTextSecondary).accessibilityHidden(true)
            BWInputField(title: prompt, text: text)
                .accessibilityLabel(title)
        }
    }
}
