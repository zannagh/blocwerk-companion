import SwiftUI

/// The web's draft notice: it can't be climbed until it is published; Edit and Publish for who may edit (Publish
/// needs holds).
struct BoulderDraftNotice: View {
    let boulder: BouldersDocumentBoulder
    let wallId: UUID
    let mayEdit: Bool
    let isBusy: Bool
    let publish: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("This is a draft — it can't be climbed until it is published.")
                .bwFont(.secondary)
                .foregroundStyle(.bwWarningText)
            if mayEdit {
                HStack(spacing: BWSpace.m) {
                    NavigationLink(value: WallRoute.editBoulder(wallId: wallId, boulderId: boulder.id)) { Text("Edit") }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    Button("Publish", action: publish)
                        .buttonStyle(BWPrimaryButtonStyle(compact: true))
                        .disabled(boulder.holds.isEmpty || isBusy)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(BWSpace.l)
        .background(.bwWarningBg, in: .rect(cornerRadius: BWRadius.card))
    }
}
