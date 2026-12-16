import SwiftUI

/// A scan-first wall still waits for its scan: continue with it, or set it aside (the wall stays; its photo or a scan
/// can be added in its settings).
struct ScanFirstResumeCard: View {
    let pending: ScanFirstPending
    let setAsideTitle: String
    let onContinue: () -> Void
    let onSetAside: () -> Void

    private var checks: Bool {
        pending.proposalScanId != nil
    }

    var body: some View {
        BWCard(title: checks ? "\(pending.wallName)'s 3D model is waiting for you" : "\(pending.wallName) is waiting for its scan") {
            Text(checks
                ? "The scan of \(pending.wallName) is being made into its 3D model. Check it when it is ready."
                : "You created \(pending.wallName) to scan it, and its scan has not been uploaded yet.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            Button(checks ? "Check the 3D model" : "Continue scanning", systemImage: "camera.viewfinder", action: onContinue)
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            Button(setAsideTitle, action: onSetAside)
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
    }
}
