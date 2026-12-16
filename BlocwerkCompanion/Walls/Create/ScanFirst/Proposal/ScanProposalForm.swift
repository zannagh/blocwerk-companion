import SwiftUI

/// The proposal and the only two things that can change on it: the main surface's angle and whether each unsure piece is
/// part of the wall. Everything else is changed later in the wall's settings.
struct ScanProposalForm: View {
    let model: ScanProposalModel
    let proposal: ScanModelProposal

    var body: some View {
        ScanProposalOutline(proposal: proposal, kept: model.kept)
        ForEach(proposal.facets) { facet in
            Text(facet.line).bwFont(.small).foregroundStyle(.bwText)
        }
        if proposal.edges.contains(where: { !$0.sure }) {
            Text("Dashed: the scan stops here. The wall may go on beyond it.")
                .bwFont(.small)
                .foregroundStyle(.bwWarningText)
        }
        ForEach(Array(proposal.unsure.enumerated()), id: \.element.id) { index, piece in
            pieceRow(piece, number: index + 1)
        }
        angleControl
        ForEach(warnings, id: \.self) { warning in
            BWNotice(text: warning, kind: .warning)
        }
        ForEach(ScanPlacementWords.tipLines(model.placement), id: \.self) { tip in
            Text("Tip: \(tip)").bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
    }

    private var warnings: [String] {
        proposal.warnings + [ScanPlacementWords.warningLine(model.placement)].compactMap(\.self)
    }

    private func pieceRow(_ piece: ScanProposalFacet, number: Int) -> some View {
        let title = "Piece \(number), \(ScanProposalFacet.metres(piece.widthMm)) × \(ScanProposalFacet.metres(piece.heightMm)) m"
        return VStack(alignment: .leading, spacing: BWSpace.s) {
            Text(title).bwFont(.secondary).foregroundStyle(.bwText)
            if let reason = piece.reason, !reason.isEmpty {
                Text("The scan is not sure: \(reason).").bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            Toggle("Part of the wall?", isOn: Binding(get: { model.isKept(piece.id) }, set: { model.setKept(piece.id, $0) }))
                .toggleStyle(.switch)
                .bwFont(.small)
                .accessibilityLabel("\(title): part of the wall?")
        }
    }

    private var angleControl: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Stepper(value: Binding(get: { model.angle }, set: model.setAngle), in: 0...90) {
                Text("Wall angle: \(model.angle)°").bwFont(.secondary).foregroundStyle(.bwText)
            }
            .accessibilityValue("\(model.angle) degrees")
            Slider(
                value: Binding(get: { Double(model.angle) }, set: { model.setAngle(Int($0.rounded())) }), in: 0...90, step: 1)
                .accessibilityLabel("Wall angle")
                .accessibilityValue("\(model.angle) degrees")
            Text("The scan measured \(proposal.angleDeg)° from vertical. Change it only if that is off.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
    }
}
