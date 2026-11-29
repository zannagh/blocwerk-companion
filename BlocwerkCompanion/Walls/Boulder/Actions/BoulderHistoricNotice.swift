import SwiftUI

/// The web's revision notice on a historic boulder, for who may edit it: the wall changed since it was set; Revise
/// Boulder, and Archive or Restore from archive.
struct BoulderHistoricNotice: View {
    let boulder: BouldersDocumentBoulder
    let wallId: UUID
    let isBusy: Bool
    let setArchived: (Bool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("The wall has changed since this boulder was created. Some holds may no longer exist.")
                .bwFont(.secondary)
                .foregroundStyle(.bwInfoText)
            HStack(spacing: BWSpace.m) {
                NavigationLink(value: WallRoute.editBoulder(wallId: wallId, boulderId: boulder.id)) {
                    Text("Revise Boulder")
                }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
                Button(boulder.isArchived ? "Restore from archive" : "Archive") { setArchived(!boulder.isArchived) }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .disabled(isBusy)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(BWSpace.l)
        .background(.bwInfoBg, in: .rect(cornerRadius: BWRadius.card))
    }
}
