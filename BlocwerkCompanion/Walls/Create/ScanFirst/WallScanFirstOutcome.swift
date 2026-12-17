import SwiftUI

/// The scan of a new wall arrived: the instance's answer. Ready leads to "Process this scan", and once processing started
/// to the model it proposes, for confirmation; a refusal is shown in the instance's words with the photo path instead (the
/// scan stays, to be processed later from the wall's 3D scans).
struct WallScanFirstOutcome: View {
    let model: WallScanFirstModel

    @Environment(\.wallAdmin) private var service
    @Environment(\.showWallRoutes) private var showWallRoutes
    @State private var showsProcess = false

    var body: some View {
        content
            .sheet(isPresented: $showsProcess) {
                if case .ready(let scanId) = model.outcome {
                    ScanProcessSheet(wallId: model.wallId, scanId: scanId) {
                        showsProcess = false
                        model.processingStarted()
                    }
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch model.outcome {
        case .ready:
            if let runner = model.runnerNotice, let text = runner.text {
                BWNotice(text: text, kind: runner.noticeKind)
            }
            Text("The scan has arrived. Process it to make the wall's 3D model.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            Button("Process this scan") { showsProcess = true }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        case .refused(let reason):
            BWNotice(text: reason, kind: .warning)
            Text("The wall is created and the scan is kept on the instance. Add a wall photo to use the wall now.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            buttons(primary: "Add a wall photo")
        case .failed(let reason):
            BWNotice(text: reason, kind: .danger)
            Button("Check again") { Task { await model.checkProcessing(service) } }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
        case .started:
            // The creator of the wall is its admin.
            WallProgressCard(wallId: model.wallId, embedded: true)
            if let scanId = model.proposalScanId {
                ScanProposalView(
                    wallId: model.wallId, scanId: scanId,
                    openWall: {
                        model.abandon()
                        showWallRoutes([.wall(model.wallId)])
                    },
                    scanAgain: model.scanAgain)
            }
        default:
            EmptyView()
        }
    }

    private func buttons(primary: String) -> some View {
        HStack(spacing: BWSpace.l) {
            Button(primary) { showWallRoutes([.wall(model.wallId), .wallSettings(model.wallId)]) }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
            Button("Open the wall") { showWallRoutes([.wall(model.wallId)]) }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
    }
}
