import SwiftUI

/// The web's grade proposal: an open one with Accept and Reject for who may resolve it, or a note for everyone else;
/// and "Propose different grade" with the grade picker for who may propose.
struct GradeProposalCard: View {
    let state: GradeProposalState
    let currentGrade: String?
    let inBetween: Bool
    let isBusy: Bool
    let accept: () -> Void
    let reject: () -> Void
    let propose: (String) async -> Bool

    @State private var isProposing = false
    @State private var grade: String?

    var body: some View {
        if let open = state.proposal {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                Text(state.canResolve
                    ? "\(open.proposedByName) proposed changing the grade to \(open.proposedGrade)"
                    : "A grade change to \(open.proposedGrade) has been proposed by \(open.proposedByName)")
                    .bwFont(.secondary)
                    .foregroundStyle(.bwText)
                if state.canResolve {
                    HStack(spacing: BWSpace.m) {
                        Button("Accept", action: accept).buttonStyle(BWPrimaryButtonStyle(compact: true))
                        Button("Reject", action: reject).buttonStyle(BWSecondaryButtonStyle(compact: true))
                    }
                    .disabled(isBusy)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .bwCard(padding: BWSpace.l)
        }
        if state.canPropose {
            proposeRow
        }
    }

    @ViewBuilder
    private var proposeRow: some View {
        if isProposing {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                SetterGradePicker(grade: $grade, inBetween: inBetween, keeping: currentGrade)
                HStack(spacing: BWSpace.m) {
                    Button("Propose") {
                        Task {
                            if let grade, await propose(grade) {
                                isProposing = false
                            }
                        }
                    }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
                    .disabled(grade == nil || isBusy)
                    Button("Cancel") { isProposing = false }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                }
            }
            .bwCard(padding: BWSpace.l)
        } else {
            Button("Propose different grade") {
                grade = nil
                isProposing = true
            }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
    }
}
