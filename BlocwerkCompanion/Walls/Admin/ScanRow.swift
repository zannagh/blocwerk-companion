import SwiftUI

/// One scan of the wall: its state and what retention does to it, "Process this scan" (or Retry, Process again) for the
/// wall's admins, and Remove for a site admin once it was received.
struct ScanRow: View {
    let scan: WallScanSummary
    let mayDelete: Bool
    let process: () -> Void
    let remove: () -> Void

    @State private var confirms = false

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            HStack(alignment: .firstTextBaseline, spacing: BWSpace.m) {
                Text(scan.line).bwFont(.small).foregroundStyle(.bwText)
                if scan.synthetic {
                    BWBadge(text: "synthetic", kind: .info)
                }
                Spacer(minLength: 0)
            }
            if let note = scan.retentionNote {
                Text(note).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            HStack(spacing: BWSpace.l) {
                if let title = scan.processTitle {
                    Button(title, action: process)
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                }
                if mayDelete && scan.receivedAt != nil && scan.status?.isBusy != true {
                    Button("Remove") { confirms = true }
                        .bwFont(.small)
                        .foregroundStyle(.bwDangerText)
                        .frame(minHeight: 44)
                }
            }
        }
        .confirmationDialog("Remove this scan and its files for good?", isPresented: $confirms, titleVisibility: .visible) {
            Button("Remove this scan", role: .destructive, action: remove)
        }
    }
}
