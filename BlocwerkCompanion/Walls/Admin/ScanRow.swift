import SwiftUI

/// One scan of the wall, and Remove for a site admin once it was received.
struct ScanRow: View {
    let scan: WallScanSummary
    let mayDelete: Bool
    let remove: () -> Void

    @State private var confirms = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: BWSpace.m) {
            Text(scan.line).bwFont(.small).foregroundStyle(.bwText)
            if scan.synthetic {
                BWBadge(text: "synthetic", kind: .info)
            }
            Spacer(minLength: 0)
            if mayDelete && scan.receivedAt != nil {
                Button("Remove") { confirms = true }
                    .bwFont(.small)
                    .foregroundStyle(.bwDangerText)
                    .frame(minHeight: 44)
            }
        }
        .confirmationDialog("Remove this scan and its files for good?", isPresented: $confirms, titleVisibility: .visible) {
            Button("Remove this scan", role: .destructive, action: remove)
        }
    }
}
