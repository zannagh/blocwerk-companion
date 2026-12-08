import SwiftUI

/// "Re-detect: what would change", as the web's review: each card answered with its accept or keep, the safe shape
/// updates accepted together, then Apply. Closing without applying discards the plan.
struct RedetectSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var model: RedetectModel

    init(wallId: UUID, panelId: UUID, client: APIClient) {
        _model = State(initialValue: RedetectModel(wallId: wallId, panelId: panelId, client: client))
    }

    var body: some View {
        NavigationStack {
            BWPage {
                BWPageTitle("Re-detect: what would change")
                if let done = model.done {
                    BWNotice(text: done, kind: .success)
                    Button("Done") { dismiss() }.buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                } else if let failure = model.failure {
                    BWNotice(text: failure, kind: .danger)
                } else if let plan = model.plan {
                    review(plan)
                } else {
                    Text("Re-detecting this panel's holds…").bwFont(.body).foregroundStyle(.bwTextSecondary)
                    ProgressView()
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(model.done == nil ? "Cancel" : "Close") { dismiss() } }
            }
        }
        .accessibilityAction(.escape) { dismiss() }
        .disabled(model.isBusy && model.plan != nil)
        // A swipe down while Apply runs would miss its answer (and leave the plan to expire).
        .interactiveDismissDisabled(model.isBusy && model.plan != nil)
        .task { await model.start() }
        .onDisappear { Task { await model.discard() } }
    }

    @ViewBuilder
    private func review(_ plan: RedetectPlan) -> some View {
        Text(RedetectText.intro(plan)).bwFont(.small).foregroundStyle(.bwTextSecondary)
        if plan.proposals.isEmpty {
            Text("Re-detect proposes nothing for this panel.").bwFont(.body).foregroundStyle(.bwText)
        }
        if model.openSafe.count > 1 {
            Button(RedetectText.bulkLabel(model.openSafe.count)) { model.acceptSafe() }
                .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        }
        ForEach(plan.proposals) { proposal in
            RedetectCard(proposal: proposal, answer: Binding(
                get: { model.answers[proposal.key] }, set: { model.answers[proposal.key] = $0 }))
        }
        let answered = plan.proposals.count { model.answers[$0.key] != nil }
        Text(RedetectText.progress(answered: answered, total: plan.proposals.count, accepted: model.accepted.count))
            .bwFont(.small).foregroundStyle(.bwTextSecondary)
        if let failure = model.applyFailure {
            BWNotice(text: failure, kind: .danger)
        }
        Button(model.applyFailure == nil ? "Apply" : "Try again") { Task { await model.apply() } }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
    }
}
