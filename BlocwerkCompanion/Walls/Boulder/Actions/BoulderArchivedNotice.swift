import SwiftUI

/// The web's notice on a boulder that is in the archive without being historic, for who may edit it: how to bring it back.
struct BoulderArchivedNotice: View {
    let isBusy: Bool
    let restore: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("This boulder is in the archive.")
                .bwFont(.secondary)
                .foregroundStyle(.bwWarningText)
            Button("Restore from archive", action: restore)
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .disabled(isBusy)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(BWSpace.l)
        .background(.bwWarningBg, in: .rect(cornerRadius: BWRadius.card))
    }
}
