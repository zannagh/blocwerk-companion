import SwiftUI

/// What can be made now: the panels, "Make training photos", and what came of it.
struct TrainingWallOfferSection: View {
    let model: TrainingWallModel
    let service: any TrainingWallService

    var body: some View {
        if let made = model.made {
            result(made)
        } else if let offer = model.offer, !offer.open.isEmpty {
            panels(offer)
        } else if model.offer != nil {
            small("There is nothing to make now: every panel photo has one already, or the wall still waits for its look-over.")
        }
    }

    private func panels(_ offer: TrainingWallOffer) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            small("People in a photo: paint them grey before you confirm.")
            ForEach(offer.open, id: \.panelId) { panel in
                Text("\(offer.name(of: panel.panelId)), \(panel.holdsText)").bwFont(.secondary).foregroundStyle(.bwText)
            }
            small("Nothing is used until you confirm each photo and an administrator approves it. What is used for training "
                + "does not carry the name of the wall.")
            Button("Make training photos") { Task { await model.makePhotos(service) } }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
            Button("Not this time") { model.dismissOffer() }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
    }

    private func result(_ made: TrainingWallMade) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text(made.summary).bwFont(.itemName).foregroundStyle(.bwTextHeading)
            if !made.made.isEmpty || !made.alreadyThere.isEmpty {
                small("Check and confirm each one under Tools, Wall Training. An administrator then decides whether it is used.")
            }
            ForEach(made.refused, id: \.panelId) { refused in
                BWNotice(text: "\(model.offer?.name(of: refused.panelId) ?? "The wall"): \(refused.message)", kind: .warning)
            }
            if !made.refused.isEmpty {
                Button("Try again") { Task { await model.showOffer(service) } }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
    }

    private func small(_ text: String) -> some View {
        Text(text).bwFont(.small).foregroundStyle(.bwTextSecondary)
    }
}
