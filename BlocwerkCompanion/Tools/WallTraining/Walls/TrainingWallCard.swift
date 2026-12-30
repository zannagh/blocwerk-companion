import SwiftUI

/// "Help improve hold detection" in Wall Settings, for the wall's owner: off by default.
struct TrainingWallCard: View {
    let model: TrainingWallModel
    let service: any TrainingWallService

    @State private var showsText = false

    var body: some View {
        if let state = model.state {
            BWCard(title: "Help improve hold detection") {
                if state.on || state.canAgreeHere {
                    toggle(state)
                } else {
                    Text(state.statusText).bwFont(.small).foregroundStyle(.bwTextSecondary)
                    TrainingWallWebLink(wallId: model.wallId)
                }
                actions(state)
                if let failure = model.failure, !showsText {
                    BWNotice(text: failure, kind: .danger)
                }
                if let facts = state.facts {
                    TrainingWallFactsView(facts: facts)
                }
            }
            .disabled(model.isBusy)
            .sheet(isPresented: $showsText) { TrainingWallTextSheet(model: model, service: service) }
            .confirmationDialog(
                model.hasCountChanged ? "The number of photos changed. Switch it off?" : "Switch it off?",
                isPresented: asksToSwitchOff, titleVisibility: .visible, presenting: model.switchOffQuestion
            ) { asked in
                Button("Switch off", role: .destructive) { Task { await model.switchOff(service, asked: asked) } }
                Button("Cancel", role: .cancel) {}
            } message: { asked in
                Text(asked.takenBackText)
            }
        }
    }

    private func toggle(_ state: TrainingWall) -> some View {
        WallToggleRow(title: "Offer this wall's photos for training", hint: state.statusText, isOn: state.on) { turnOn in
            if turnOn {
                showsText = true
            } else {
                Task { await model.askToSwitchOff(service) }
            }
        }
        .disabled(!state.on && !state.canSwitchOn)
    }

    private var asksToSwitchOff: Binding<Bool> {
        Binding(get: { model.switchOffQuestion != nil }, set: { if !$0 { model.dropSwitchOffQuestion() } })
    }

    @ViewBuilder
    private func actions(_ state: TrainingWall) -> some View {
        if state.on && state.canSwitchOn && (state.notice != nil || state.textChanged) {
            Button(state.notice != nil ? "Read what training photos are used for" : "Read the new text") { showsText = true }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        } else if state.on && state.canSwitchOn {
            if model.offer == nil {
                Button("Make training photos now") { Task { await model.showOffer(service) } }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            } else {
                TrainingWallOfferSection(model: model, service: service)
            }
        }
    }
}
