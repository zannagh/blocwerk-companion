import SwiftUI

/// "Re-detect: what would change", as the web's review: each card answered with its accept or keep, the safe shape
/// updates accepted together, then Apply. Closing without applying discards the plan.
struct RedetectSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.wallDataSource) private var source
    @State private var model: RedetectModel
    @State private var photo = RedetectPhoto.loading
    /// The panel's photo.
    private let sha: String?

    init(wallId: UUID, panelId: UUID, sha: String?, client: APIClient) {
        self.sha = sha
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
        .task {
            await model.start()
            await loadPhoto()
        }
        .onDisappear { Task { await model.discard() } }
    }

    private func loadPhoto() async {
        guard let plan = model.plan, !plan.proposals.isEmpty else {
            return
        }
        guard let sha, WallPaths.isSha(sha), let source,
              let found = await WallImageCache.shared.image(
                  wallId: model.wallId, sha: sha, widths: WallPhotoWidths.zoomed + WallPhotoWidths.card, source: source),
              plan.fits(found.image.size)
        else {
            photo = .missing
            return
        }
        photo = .shown(found.image)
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
        // Lazy: a plan can have hundreds of cards, each with two pictures.
        LazyVStack(alignment: .leading, spacing: BWSpace.xxl) {
            ForEach(plan.proposals) { proposal in
                RedetectCard(proposal: proposal, photo: photo, pictures: model.pictures(of: proposal), answer: Binding(
                    get: { model.answers[proposal.key] }, set: { model.answers[proposal.key] = $0 }))
            }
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
