import SwiftUI

/// The web's notice on a boulder marked for review: "Confirm, it still works" when no hold of it moved, and Revise
/// Boulder; Archive when a hold moved. Somebody who may not edit it reads the notice without the buttons.
struct BoulderReviewNotice: View {
    let state: BoulderReviewState
    let boulderId: UUID
    let wallId: UUID
    let mayEdit: Bool
    let isBusy: Bool
    let confirm: () -> Void
    let archive: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("\(Text(state.title).bold()) Check that it still works.")
                .bwFont(.secondary)
                .foregroundStyle(.bwWarningText)
            if mayEdit {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: BWSpace.m) { buttons }
                    VStack(alignment: .leading, spacing: BWSpace.m) { buttons }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(BWSpace.l)
        .background(.bwWarningBg, in: .rect(cornerRadius: BWRadius.card))
    }

    @ViewBuilder
    private var buttons: some View {
        if state.mayConfirm {
            Button("Confirm, it still works", action: confirm)
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
                .disabled(isBusy)
            revise.buttonStyle(BWSecondaryButtonStyle(compact: true))
        } else {
            revise.buttonStyle(BWPrimaryButtonStyle(compact: true))
            if state.mayArchive {
                Button("Archive", action: archive)
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .disabled(isBusy)
            }
        }
    }

    private var revise: some View {
        NavigationLink(value: WallRoute.editBoulder(wallId: wallId, boulderId: boulderId)) { Text("Revise Boulder") }
    }
}
