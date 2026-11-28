import SwiftUI

/// The setter page, as the web's Create Boulder, Add Variant, Revise Boulder and Edit Draft pages: the variant
/// notice, name and grade, the hold picker, rules, styles and the save buttons. Saving queues the boulder.
struct BoulderEditorView: View {
    @Environment(\.wallDataSource) private var source
    @Environment(MarkQueue.self) private var queue
    @Environment(\.dismiss) private var dismiss
    @State private var model: BoulderEditorModel

    init(wallId: UUID, mode: BoulderEditorMode) {
        _model = State(initialValue: BoulderEditorModel(wallId: wallId, mode: mode))
    }

    var body: some View {
        BWPage {
            BWBackTitle(title: model.title)
            switch model.state {
            case .loading:
                BWLoadingText()
            case .failed(let message):
                BWEmptyState(title: "This can't be set here", message: message)
            case .ready:
                if let grid = model.grid {
                    form(grid: grid)
                }
            }
        }
        .bwTopBar()
        .task(id: source?.cacheIdentity) {
            if model.state != .ready {
                await model.load(from: source)
            }
        }
    }

    @ViewBuilder
    private func form(grid: WallPanelGrid) -> some View {
        if let origin = model.variantOrigin {
            BWNotice(
                text: "Starting from all holds of \(origin). Remove or add holds and set the grade; the original stays as it is.",
                kind: .info)
        }
        if model.missingHolds > 0 {
            BWNotice(text: "Some holds from the original boulder may no longer exist on the wall.")
        }
        BoulderNameField(name: $model.name) { model.shuffleName() }
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text("Proposed Grade").bwFont(.small).foregroundStyle(.bwTextSecondary)
            SetterGradePicker(grade: $model.grade)
        }
        HoldPickerView(model: model, grid: grid)
        SetterRulesCard(model: model)
        StyleChips(value: $model.styles)
        SetterSubmitRow(model: model) { isDraft in save(isDraft: isDraft) }
    }

    private func save(isDraft: Bool) {
        let draft = model.draft(isDraft: isDraft)
        let action: MarkAction = model.isRevise
            ? .reviseBoulder(draft, original: model.original, requestId: UUID()) : .createBoulder(draft, requestId: UUID())
        queue.add(QueuedMark(wallId: model.wallId, boulderId: draft.id, action: action))
        dismiss()
    }
}
