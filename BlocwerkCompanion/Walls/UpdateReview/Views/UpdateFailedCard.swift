import SwiftUI

/// The wall's last panel update failed: why, that the wall is unchanged, and the ways on. *Try again* opens the panel
/// photos, *Put away* throws the failed update away for all admins.
struct UpdateFailedCard: View {
    let wallId: UUID
    let error: String?
    let isPuttingAway: Bool
    let failure: String?
    let putAway: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text(UpdateRunCopy.failedTitle).bwFont(.button).foregroundStyle(.bwDangerText)
            Text(UpdateRunCopy.failedText(error)).bwFont(.small).foregroundStyle(.bwText)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: BWSpace.m) { buttons }
                VStack(alignment: .leading, spacing: BWSpace.m) { buttons }
            }
            if let failure {
                Text(failure).bwFont(.small).foregroundStyle(.bwDangerText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(BWSpace.l)
        .background(.bwDangerBg, in: .rect(cornerRadius: BWRadius.card))
    }

    @ViewBuilder
    private var buttons: some View {
        NavigationLink(value: WallRoute.panelPhotos(wallId)) { Text("Try again") }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
        Button("Put away", action: putAway)
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
            .disabled(isPuttingAway)
    }
}
