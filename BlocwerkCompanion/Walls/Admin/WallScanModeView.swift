import SwiftUI

/// "3D scan", as the web's setting: let this app upload scans of the wall, and the scans the wall received.
/// Once a scan was applied the wall stays on scans (the web's locked message says how to go back).
struct WallScanModeView: View {
    @Environment(\.wallAdmin) private var service
    @State private var model: WallAdminModel

    init(wallId: UUID) {
        _model = State(initialValue: WallAdminModel(wallId: wallId))
    }

    var body: some View {
        BWPage {
            BWBackTitle(title: "3D scan")
            if let failure = model.failure {
                BWNotice(text: failure, kind: .danger)
            }
            if let scans = model.scans {
                content(scans)
            } else if model.failure == nil {
                BWLoadingText()
            }
        }
        .bwTopBar()
        .disabled(model.isBusy)
        .task { await model.loadScans(service) }
    }

    @ViewBuilder
    private func content(_ scans: WallScanSettings) -> some View {
        BWCard {
            WallToggleRow(
                title: "3D scan: update this wall with the Blocwerk Companion app",
                hint: scans.canSwitchToPanels
                    ? "Lets admins and moderators upload scans of this wall from the Blocwerk Companion app. Nothing changes for "
                        + "climbers, and you can switch it off again until a scan has been applied."
                    : WallScanSettings.lockedMessage,
                isOn: scans.mode == .scan
            ) { on in Task { await model.setScanMode(service, on: on) } }
            .disabled(!scans.canToggle)
        }
        if !scans.scans.isEmpty {
            BWCard(title: "Scans") {
                ForEach(scans.scans) { scan in
                    ScanRow(scan: scan, mayDelete: scans.mayDeleteScans) {
                        Task { await model.deleteScan(service, scan) }
                    }
                }
            }
        }
    }
}
