import SwiftUI

/// "3D scans", as the web's list in the wall's settings: each scan with its state, "Process this scan" (or "Check the 3D
/// model" for a scan-made model waiting for confirmation) and Remove. Every
/// wall takes scans, so the former on/off setting is gone (the server ignores it). An imported scan's update is reviewed
/// on the wall itself. While a scan is being processed the list is read again every 15 s.
struct WallScanModeView: View {
    @Environment(\.wallAdmin) private var service
    @Environment(\.showWallRoutes) private var showWallRoutes
    @State private var model: WallScanListModel
    /// The scan whose proposed 3D model is open for confirmation.
    @State private var confirming: WallScanSummary?

    init(wallId: UUID) {
        _model = State(initialValue: WallScanListModel(wallId: wallId))
    }

    var body: some View {
        BWPage {
            BWPageTitle("3D scans")
            if let failure = model.failure {
                BWNotice(text: failure, kind: .danger)
            }
            if let notice = model.notice {
                BWNotice(text: notice, kind: .info)
            }
            if let scans = model.scans {
                content(scans)
            } else if model.failure == nil {
                BWLoadingText()
            }
        }
        .bwTopBar()
        .disabled(model.isBusy)
        .task { await model.load(service) }
        .task(id: model.hasScanInProgress) { await model.follow(service) }
        .sheet(item: $model.processing, onDismiss: { Task { await model.sheetClosed(service) } }) { scan in
            ScanProcessSheet(wallId: model.wallId, scanId: scan.scanId) {
                Task { await model.started(service, scan.scanId) }
            }
        }
        .sheet(item: $confirming, onDismiss: { Task { await model.load(service) } }) { scan in
            BWPage {
                BWCard(title: "The wall's 3D model") {
                    ScanProposalView(
                        wallId: model.wallId, scanId: scan.scanId,
                        openWall: {
                            confirming = nil
                            showWallRoutes([.wall(model.wallId)])
                        },
                        scanAgain: { confirming = nil }, inList: true)
                }
            }
        }
    }

    @ViewBuilder
    private func content(_ scans: WallScanSettings) -> some View {
        if scans.scans.isEmpty {
            BWEmptyState(message: "No scans of this wall yet. Scans taken with the Wall scan tool show up here.")
        } else {
            BWCard(title: "Scans") {
                ForEach(scans.scans) { scan in
                    ScanRow(scan: scan, mayDelete: scans.mayDeleteScans) {
                        if scan.status == .modelProposed {
                            confirming = scan
                        } else {
                            model.processing = scan
                        }
                    } remove: {
                        Task { await model.delete(service, scan) }
                    }
                }
            }
        }
    }
}
