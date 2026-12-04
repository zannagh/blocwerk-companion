import SwiftUI

/// "Which panel is this?" for one new photo: the panels with their old photos, one preselected, and a confirm.
struct PanelQuestionView: View {
    let model: PanelPhotosModel
    let photo: String
    let retake: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var showsEmpty = false
    @State private var asksToDelete = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BWSpace.xxl) {
                Text("Which panel is this?")
                    .bwFont(.pageTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                VStack(alignment: .leading, spacing: BWSpace.s) {
                    Text("New photo").bwFont(.overline).foregroundStyle(.bwTextSecondary)
                    PanelNewPhoto(url: model.store?.url(photo), fills: false)
                        .frame(height: 220)
                }
                if let plan = model.plan {
                    choices(plan)
                }
            }
            .padding(BWSpace.xxl)
        }
        .background(.bwBg)
        .safeAreaInset(edge: .bottom) { confirmBar }
        .confirmationDialog("Delete this photo?", isPresented: $asksToDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive, action: retake)
        }
        .onChange(of: model.guess) { _, guess in
            if let guess {
                AccessibilityNotification.Announcement("\(guess.cell.name). \(guess.reason.label)").post()
            }
        }
    }

    @ViewBuilder
    private func choices(_ plan: PanelPhotoPlan) -> some View {
        if plan.livePlaces.isEmpty {
            Text("This wall has no earlier photos. Start with the middle of the wall.")
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
        } else {
            Text("Photos until now").bwFont(.overline).foregroundStyle(.bwTextSecondary)
            grid(plan.livePlaces, plan: plan)
        }
        if plan.livePlaces.isEmpty || showsEmpty || isOnEmptyPlace(plan) {
            grid(plan.emptyPlaces, plan: plan)
        } else if !plan.emptyPlaces.isEmpty {
            Button("It is a new panel", systemImage: "plus") { showsEmpty = true }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
    }

    private func grid(_ places: [PanelPlace], plan: PanelPhotoPlan) -> some View {
        LazyVGrid(columns: columns, spacing: BWSpace.xl) {
            ForEach(places) { place in
                PanelChoiceTile(
                    wallId: model.wallId, place: place, guess: model.guess,
                    hasPhoto: plan.draft.answer(for: place.cell) != nil, isSelected: model.selected == place.cell
                ) { model.choose(place.cell) }
            }
        }
    }

    private var columns: [GridItem] {
        typeSize.isAccessibilitySize
            ? [GridItem(.flexible())] : [GridItem(.adaptive(minimum: 140), spacing: BWSpace.xl, alignment: .top)]
    }

    private func isOnEmptyPlace(_ plan: PanelPhotoPlan) -> Bool {
        plan.emptyPlaces.contains { $0.cell == model.selected }
    }

    private var confirmBar: some View {
        VStack(spacing: BWSpace.m) {
            if let failure = model.failure {
                BWNotice(text: failure, kind: .danger)
            }
            if let cell = model.selected, model.draft.answer(for: cell) != nil {
                Text("The new photo you already have for the \(cell.nameInSentence) goes back to the photos to sort.")
                    .bwFont(.small)
                    .foregroundStyle(.bwWarningText)
                    .multilineTextAlignment(.center)
            }
            Button(confirmTitle) { model.confirm() }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                .disabled(model.selected == nil || !model.isReady)
            Button("Delete and take it again", systemImage: "arrow.counterclockwise") { asksToDelete = true }
                .bwFont(.compactButton)
                .multilineTextAlignment(.center)
                .foregroundStyle(.bwAccent)
                .frame(minHeight: 44)
                .disabled(!model.isReady)
        }
        .padding(.horizontal, BWSpace.xxl)
        .padding(.top, BWSpace.xl)
        .frame(maxWidth: .infinity)
        .background(.bwBgSurface)
    }

    private var confirmTitle: String {
        model.selected.map { "Yes, \($0.nameInSentence)" } ?? "Choose a panel"
    }
}
