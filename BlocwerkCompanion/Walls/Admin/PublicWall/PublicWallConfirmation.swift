import SwiftUI

/// The three points, nothing ticked beforehand, and the button that needs them all.
struct PublicWallConfirmation: View {
    @Bindable var model: PublicWallModel
    let makePublic: () -> Void

    var body: some View {
        Text("Before the wall goes public, confirm each point:")
            .bwFont(.secondary)
            .foregroundStyle(.bwText)
        PublicWallPointRow(text: PublicWallChecklist.visitorsSeeText, isOn: $model.checklist.visitorsSee)
        PublicWallPointRow(text: PublicWallChecklist.photosText, isOn: $model.checklist.photosLookedOver)
        PublicWallPointRow(text: PublicWallChecklist.membersText, isOn: $model.checklist.membersKnow)
        ViewThatFits(in: .horizontal) {
            HStack(spacing: BWSpace.m) { buttons }
            VStack(alignment: .leading, spacing: BWSpace.m) { buttons }
        }
    }

    @ViewBuilder
    private var buttons: some View {
        Button("Make this wall public", action: makePublic)
            .buttonStyle(BWPrimaryButtonStyle(compact: true))
            .disabled(!model.checklist.isComplete)
        Button("Cancel") { model.cancel() }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
    }
}
