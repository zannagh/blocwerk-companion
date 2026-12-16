import SwiftUI

/// After a scan of a wall without a model was sent off: wait for the model it proposes, then show it for confirmation
/// ("Looks right") or to scan again. `scanAgain` runs once the proposal was discarded, or after a failed processing.
struct ScanProposalView: View {
    let openWall: () -> Void
    let scanAgain: () -> Void

    @Environment(\.wallAdmin) private var service
    @State private var model: ScanProposalModel
    /// Bumped by Check again: starts the waiting over.
    @State private var attempt = 0

    init(wallId: UUID, scanId: UUID, openWall: @escaping () -> Void, scanAgain: @escaping () -> Void) {
        _model = State(initialValue: ScanProposalModel(wallId: wallId, scanId: scanId))
        self.openWall = openWall
        self.scanAgain = scanAgain
    }

    var body: some View {
        content
            .task(id: attempt) { await model.waitForProposal(service) }
            .onChange(of: model.stage) { _, stage in
                if stage == .discarded {
                    scanAgain()
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch model.stage {
        case .waiting:
            BWLoadingText()
            note("Making the wall's 3D model from the scan. This takes some minutes; you can leave this page.")
        case .stopped(let reason):
            BWNotice(text: reason, kind: .info)
            Button("Check again") { attempt += 1 }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
        case .proposed, .sending:
            proposed
        case .confirmed:
            note("The 3D model is the wall's now. Its holds are being found; the wall's update review shows them.")
            openWallButton
        case .discarded:
            EmptyView()
        case .failed(let reason):
            failed(reason)
        case .conflict(let reason):
            BWNotice(text: reason, kind: .warning)
            openWallButton
        }
    }

    @ViewBuilder
    private var proposed: some View {
        if let proposal = model.proposal {
            note("Check the wall the scan found. Only the angle and the unsure pieces can be changed here.")
            ScanProposalForm(model: model, proposal: proposal)
            if let notice = model.notice {
                BWNotice(text: notice, kind: .danger)
            }
            HStack(spacing: BWSpace.l) {
                Button("Looks right") { Task { await model.confirm(service) } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
                    .accessibilityHint("Makes this the wall's 3D model and finds its holds.")
                Button("Scan again") { Task { await model.discard(service) } }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .accessibilityHint("Drops this model. The wall stays, and you scan it again.")
            }
            .disabled(model.stage == .sending)
        }
    }

    @ViewBuilder
    private func failed(_ reason: String) -> some View {
        BWNotice(text: reason, kind: .danger)
        ForEach(ScanPlacementWords.tipLines(model.placement), id: \.self) { tip in
            note("Tip: \(tip)")
        }
        HStack(spacing: BWSpace.l) {
            Button("Scan again", action: scanAgain)
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
            openWallButton
        }
    }

    private var openWallButton: some View {
        Button("Open the wall", action: openWall)
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
    }

    private func note(_ text: String) -> some View {
        Text(text).bwFont(.small).foregroundStyle(.bwTextSecondary)
    }
}
