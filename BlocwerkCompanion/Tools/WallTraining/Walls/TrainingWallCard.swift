import SwiftUI

/// "Help improve hold detection" in Wall Settings, for the wall's owner: off by default.
struct TrainingWallCard: View {
    let model: TrainingWallModel
    let service: any TrainingWallService

    @State private var showsText = false
    @State private var asksToSwitchOff = false

    var body: some View {
        if let state = model.state {
            BWCard(title: "Help improve hold detection") {
                WallToggleRow(
                    title: "Offer this wall's photos for training", hint: state.statusText, isOn: state.on
                ) { turnOn in
                    if turnOn {
                        showsText = true
                    } else {
                        asksToSwitchOff = true
                    }
                }
                .disabled(!state.on && !state.canSwitchOn)
                actions(state)
                if let failure = model.failure, !showsText {
                    BWNotice(text: failure, kind: .danger)
                }
                what
            }
            .disabled(model.isBusy)
            .sheet(isPresented: $showsText) { TrainingWallTextSheet(model: model, service: service) }
            .confirmationDialog("Switch it off?", isPresented: $asksToSwitchOff, titleVisibility: .visible) {
                Button("Switch off", role: .destructive) { Task { await model.switchOff(service) } }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(state.takenBackText)
            }
        }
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

    private var what: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text("Used: the wall photos, once you have confirmed them, and the outline, colour and kind of each hold.")
            Text("Not used: the name of the wall, its place or its members; boulders, comments, videos and 3D scans; people "
                + "you paint grey before you confirm.")
            Text("What is written on the wall and the room around it stay visible. The administrators of this Blocwerk server "
                + "look at every photo before it is used. The photos are not published; the trained detector may be.")
        }
        .bwFont(.small)
        .foregroundStyle(.bwTextSecondary)
    }
}
